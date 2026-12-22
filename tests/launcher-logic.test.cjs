const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInNewContext } = require('node:vm');
const { test } = require('node:test');
const assert = require('node:assert/strict');

const logic = {};
runInNewContext(
    readFileSync(join(__dirname, '../.config/quickshell/launcher/LauncherLogic.js'), 'utf8')
        .replace(/^\.pragma library\s*/, ''),
    logic
);

const host = value => structuredClone(value);

test('buildApplicationIndex ignore les entrées nulles et normalise les champs', () => {
    assert.deepEqual(host(logic.buildApplicationIndex(null)), []);
    const apps = [
        null,
        { id: 'org.gnome.Nautilus', name: 'Fichiers', comment: 'Gestionnaire', execString: 'nautilus -w' },
        { name: 'Kitty', command: ['/usr/bin/kitty'] },
    ];
    const index = logic.buildApplicationIndex(apps);
    assert.equal(index.length, 2);
    assert.equal(index[0].key, 'org.gnome.Nautilus');
    assert.equal(index[0].name, 'fichiers');
    assert.equal(index[0].comment, 'gestionnaire');
    assert.equal(index[0].exec, 'nautilus -w');
    assert.equal(index[0].id, 'org.gnome.nautilus');
    assert.equal(index[1].key, 'Kitty');
    assert.equal(index[1].exec, '/usr/bin/kitty');
});

test('filterAndSortApps trie par MRU sans requête et privilégie startsWith avec requête', () => {
    const kitty = { id: 'kitty', name: 'Kitty', comment: 'Terminal', execString: 'kitty' };
    const code = { id: 'codium', name: 'VSCodium', comment: 'Éditeur de code', execString: 'codium' };
    const term = { id: 'term-notes', name: 'Notes', comment: 'Prendre des notes terminal', execString: 'notes' };
    const kCalc = { id: 'kcalc', name: 'KCalc', comment: 'Calculatrice', execString: 'kcalc' };
    const index = logic.buildApplicationIndex([kitty, code, term, kCalc]);
    const snapshot = index.slice();

    const history = { kitty: 2, codium: 10, 'term-notes': 5 };

    // Sans requête : ordre décroissant de fréquence puis alphabétique
    const emptyQuery = logic.filterAndSortApps(index, '   ', history);
    assert.deepEqual(host(emptyQuery.map(a => a.id)), ['codium', 'term-notes', 'kitty', 'kcalc']);

    // Avec requête "term" : startsWith absent → tri par MRU dans comment/exec
    const termQuery = logic.filterAndSortApps(index, 'term', history);
    assert.deepEqual(host(termQuery.map(a => a.id)), ['term-notes', 'kitty']);

    // Avec requête "k" : startsWith ('KCalc', 'Kitty') avant ceux qui matchent ailleurs
    const kQuery = logic.filterAndSortApps(index, 'K', { kcalc: 1, kitty: 5 });
    assert.deepEqual(host(kQuery.map(a => a.id)), ['kitty', 'kcalc']);

    // Non-mutation du tableau d'index
    assert.deepEqual(index, snapshot);
});

test('computeTopCommands filtre, trie par fréquence décroissante et limite à 5', () => {
    assert.deepEqual(host(logic.computeTopCommands(null, '', 5)), []);
    const cmdHistory = {
        '': 99,
        '   ': 50,
        'htop': 4,
        'btop': 12,
        'git status': 8,
        'git diff': 3,
        'pacman -Syu': 15,
        'journalctl -xe': 6,
        'fastfetch': 1,
    };

    const topAll = logic.computeTopCommands(cmdHistory, '', 5);
    assert.equal(topAll.length, 5);
    assert.deepEqual(host(topAll.map(e => e.command)), [
        'pacman -Syu',
        'btop',
        'git status',
        'journalctl -xe',
        'htop',
    ]);

    const filtered = logic.computeTopCommands(cmdHistory, 'GIT', 5);
    assert.deepEqual(host(filtered), [
        { command: 'git status', count: 8 },
        { command: 'git diff', count: 3 },
    ]);
});

test('pruneCmdHistory borne l\'historique avec rétrocompatibilité et éviction par récence', () => {
    const legacy = {
        '': 100,
        'ls': 1,
        'btop': 10,
        'htop': 5,
        'git status': 8,
    };
    const snapshot = structuredClone(legacy);
    const pruned = host(logic.pruneCmdHistory(legacy, 2));
    assert.deepEqual(pruned, {
        btop: { count: 10, last: 0 },
        'git status': { count: 8, last: 0 },
    });
    assert.deepEqual(legacy, snapshot);
    assert.deepEqual(host(logic.pruneCmdHistory(null, 10)), {});

    // 100 entrées à count=1 : ajouter "zzz-nouvelle" plus récente doit évincer la plus ancienne
    const full = {};
    for (let i = 0; i < 100; i++) {
        full[`cmd-${String(i).padStart(3, '0')}`] = { count: 1, last: 1000 + i };
    }
    const afterRecord = host(logic.recordCommand(full, 'zzz-nouvelle', 5000, 100));
    assert.equal(Object.keys(afterRecord).length, 100);
    assert.deepEqual(afterRecord['zzz-nouvelle'], { count: 1, last: 5000 });
    assert.equal(afterRecord['cmd-000'], undefined);
    assert.ok(afterRecord['cmd-001']);
});

test('recordCommand protège une nouvelle commande à count=1 face à 100 entrées à count=2', () => {
    const fullAtTwo = {};
    for (let i = 0; i < 100; i++) {
        fullAtTwo[`cmd-${String(i).padStart(3, '0')}`] = { count: 2, last: 1000 + i };
    }
    const updated = host(logic.recordCommand(fullAtTwo, 'nouvelle-cmd', 9000, 100));
    assert.equal(Object.keys(updated).length, 100);
    assert.deepEqual(updated['nouvelle-cmd'], { count: 1, last: 9000 });
    assert.equal(updated['cmd-000'], undefined);
    assert.ok(updated['cmd-001']);
    assert.ok(updated['cmd-099']);
});

test('une commande neuve reste dans l\'historique plein après d\'autres ajouts', () => {
    let history = {};
    for (let i = 0; i < 100; i++) history[`cmd-${i}`] = { count: 2, last: 1000 + i };
    history = logic.recordCommand(history, 'neuve', 9000, 100);
    for (let i = 0; i < 20; i++) history = logic.recordCommand(history, `autre-${i}`, 9001 + i, 100);
    assert.ok(history.neuve);
    assert.equal(Object.keys(history).length, 100);
});

test('buildLaunchCommand ouvre un terminal pour les entrées Terminal=true', () => {
    assert.deepEqual(
        host(logic.buildLaunchCommand({ command: ['btop'], runInTerminal: true }, 'kitty')),
        ['uwsm', 'app', '--', 'kitty', 'btop']
    );
    assert.deepEqual(
        host(logic.buildLaunchCommand({ command: ['firefox', '-P'], runInTerminal: false }, 'kitty')),
        ['uwsm', 'app', '--', 'firefox', '-P']
    );
    assert.deepEqual(
        host(logic.buildLaunchCommand({ execString: 'mpv %U' }, 'kitty')),
        ['uwsm', 'app', '--', 'mpv']
    );
    assert.deepEqual(host(logic.buildLaunchCommand({}, 'kitty')), []);
});

test('la recherche ignore les accents et la casse', () => {
    const index = logic.buildApplicationIndex([{ id: 'ed', name: 'Éditeur de texte' }, { id: 'x', name: 'Autre' }]);
    for (const query of ['editeur', 'ÉDITEUR', 'éditeur']) {
        assert.equal(logic.filterAndSortApps(index, query, {}).length, 1, query);
    }
});

test('parseExecString découpe les arguments, gère les guillemets et nettoie les codes freedesktop', () => {
    assert.deepEqual(host(logic.parseExecString('')), []);
    assert.deepEqual(host(logic.parseExecString(null)), []);
    assert.deepEqual(
        host(logic.parseExecString('/usr/bin/nautilus --new-window %U')),
        ['/usr/bin/nautilus', '--new-window']
    );
    assert.deepEqual(
        host(logic.parseExecString('"/opt/My App/bin" --title="Mon titre" \'arg simple\' %F %%done')),
        ['/opt/My App/bin', '--title=Mon titre', 'arg simple', '%done']
    );
    assert.deepEqual(
        host(logic.parseExecString('env FOO=bar\\ baz cmd %i %c %k')),
        ['env', 'FOO=bar baz', 'cmd']
    );
});

test('evaluateExpression évalue arithmétique, fonctions et virgule décimale sans eval', () => {
    assert.equal(logic.evaluateExpression('').ok, false);
    assert.equal(logic.evaluateExpression('2 + 3 * 4').formatted, '14');
    assert.equal(logic.evaluateExpression('(2 + 3) * 4').formatted, '20');
    assert.equal(logic.evaluateExpression('2^10').formatted, '1024');
    assert.equal(logic.evaluateExpression('2^3^2').formatted, '512');
    assert.equal(logic.evaluateExpression('-5 + 12,5 * 2').formatted, '20');
    assert.equal(logic.evaluateExpression('0.1 + 0.2').formatted, '0.3');
    assert.equal(logic.evaluateExpression('sqrt(144) + round(3,6)').formatted, '16');
    assert.equal(logic.evaluateExpression('min(10, 4; 7)').formatted, '4');
    assert.equal(logic.evaluateExpression('min(3,4)').formatted, '3');
    assert.equal(logic.evaluateExpression('max(1,5; 2)').formatted, '2');
    assert.equal(logic.evaluateExpression('min(round(3,6),9)').formatted, '4');
    assert.equal(logic.evaluateExpression('-2^2').formatted, '-4');
    assert.equal(logic.evaluateExpression('(-2)^2').formatted, '4');
    assert.equal(logic.evaluateExpression('2^-1').formatted, '0.5');
    assert.equal(logic.evaluateExpression('3 * -2').formatted, '-6');
    assert.equal(logic.evaluateExpression('sin(pi)').formatted, '0');
    assert.equal(logic.evaluateExpression('1 / 0').ok, false);
    assert.equal(logic.evaluateExpression('process.exit(1)').ok, false);
});

test('filterWindows extrait, filtre et trie les fenêtres Hyprland', () => {
    const tops = [
        null,
        { address: 'abc1', title: 'Terminal — fish', activated: true, workspace: { id: 1 }, lastIpcObject: { class: 'kitty' } },
        { address: '0xdef2', title: 'Firefox Nightly', activated: false, workspace: { name: '2' }, lastIpcObject: { class: 'firefox' } },
        { address: '0x999', title: 'Paramètres audio', activated: false, workspace: { id: 3 }, wayland: { appId: 'pavucontrol' } },
    ];
    const all = host(logic.filterWindows(tops, ''));
    assert.equal(all.length, 3);
    // Fenêtres inactives avant la fenêtre déjà active
    assert.equal(all[2].address, '0xabc1');

    const ff = host(logic.filterWindows(tops, 'fire'));
    assert.equal(ff.length, 1);
    assert.equal(ff[0].address, '0xdef2');
    assert.equal(ff[0].workspace, '2');

    const byWs = host(logic.filterWindows(tops, 'pavu'));
    assert.equal(byWs.length, 1);
    assert.equal(byWs[0].appClass, 'pavucontrol');
});

test('parseClipboardEntries et filterClipboardEntries analysent et filtrent cliphist', () => {
    const raw = [
        '12\tBonjour   le\tmonde',
        'malformed_line_without_tab',
        '11\t[[ binary data 42 KiB png 1920x1080 ]]',
        '10\thttps://hypr.land',
    ].join('\n');

    const parsed = host(logic.parseClipboardEntries(raw, 10));
    assert.equal(parsed.length, 3);
    assert.equal(parsed[0].id, '12');
    assert.equal(parsed[0].preview, 'Bonjour le monde');
    assert.equal(parsed[0].isImage, false);
    assert.equal(parsed[1].isImage, true);

    const hits = host(logic.filterClipboardEntries(parsed, 'HYPR', 10));
    assert.equal(hits.length, 1);
    assert.equal(hits[0].id, '10');
});
