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
