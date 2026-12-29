const { execFileSync, spawnSync } = require('node:child_process');
const {
    appendFileSync,
    cpSync,
    existsSync,
    lstatSync,
    mkdirSync,
    mkdtempSync,
    readdirSync,
    readFileSync,
    readlinkSync,
    rmSync,
    symlinkSync,
    writeFileSync,
} = require('node:fs');
const { tmpdir } = require('node:os');
const { join } = require('node:path');
const { test } = require('node:test');
const assert = require('node:assert/strict');

const repoRoot = join(__dirname, '..');
const setupScript = join(repoRoot, 'setup.sh');
const installDir = join(repoRoot, 'install');
const pkgDir = join(installDir, 'packages');

function parsePkgFile(filePath) {
    return readFileSync(filePath, 'utf8')
        .split('\n')
        .map((line) => line.replace(/#.*$/, '').trim())
        .filter(Boolean);
}

test('les catalogues de paquets existent, sont valides et sans doublons', () => {
    const expectedFiles = [
        'official-core.txt',
        'optional-desktop.txt',
        'optional-apps.txt',
        'hdg-tools.txt',
        'aur.txt',
    ];
    const pkgNameRegex = /^[a-z0-9@._+-]+$/;
    const seen = new Map();

    for (const name of expectedFiles) {
        const fullPath = join(pkgDir, name);
        assert.ok(existsSync(fullPath), `Catalogue manquant : ${name}`);
        const pkgs = parsePkgFile(fullPath);

        if (name !== 'aur.txt') {
            assert.ok(pkgs.length > 0, `Catalogue vide : ${name}`);
        }

        for (const pkg of pkgs) {
            assert.match(pkg, pkgNameRegex, `Nom de paquet invalide dans ${name} : ${pkg}`);
            if (name !== 'aur.txt') {
                assert.equal(
                    seen.has(pkg),
                    false,
                    `Paquet en doublon '${pkg}' dans ${name} et ${seen.get(pkg)}`
                );
                seen.set(pkg, name);
            }
        }
    }
});

test('setup.sh --help retourne 0 et affiche la syntaxe', () => {
    const out = execFileSync(setupScript, ['--help'], { encoding: 'utf8' });
    assert.match(out, /Usage: \.\/setup\.sh/);
    assert.match(out, /--dry-run/);
    assert.match(out, /--minimal/);
    assert.match(out, /--only/);
});

test('setup.sh --minimal --dry-run simule les 5 étapes sans erreur', () => {
    const out = execFileSync(setupScript, ['--minimal', '--dry-run'], {
        encoding: 'utf8',
    });
    assert.match(out, /Étape 1\/5/);
    assert.match(out, /Étape 2\/5/);
    assert.match(out, /Étape 3\/5/);
    assert.match(out, /Étape 4\/5/);
    assert.match(out, /Étape 5\/5/);
    assert.match(out, /Display manager inchangé/);
});

test('setup.sh --yes --dm greetd --dry-run configure tuigreet avec uwsm start -- hyprland.desktop', () => {
    const out = execFileSync(setupScript, ['--yes', '--dm', 'greetd', '--dry-run'], {
        encoding: 'utf8',
    });
    assert.match(out, /greetd-tuigreet/);
    assert.match(out, /uwsm start -- hyprland\.desktop/);
    assert.match(out, /\/var\/cache\/tuigreet/);
    assert.match(out, /\[DRY-RUN\]\s+lien :/);
});

test('les outils hdg suivent les outils bureau optionnels et hdg-bluetooth remplace BlueZ', () => {
    const tools = parsePkgFile(join(pkgDir, 'hdg-tools.txt'));
    const install = (names) => `sudo pacman -S --needed --noconfirm ${names.join(' ')}\n`;

    const full = execFileSync(setupScript, ['--yes', '--dm', 'none', '--dry-run'], { encoding: 'utf8' });
    assert.ok(full.includes(install(['hdg-audio', ...tools])));
    assert.match(full, /disable --now bluetooth\.service[\s\S]*enable --now hdg-bluetooth\.service/);

    const minimal = execFileSync(setupScript, ['--minimal', '--dry-run'], { encoding: 'utf8' });
    assert.ok(minimal.includes(install(['hdg-audio'])));
});

test("le montage automatique vient de l'agent de hdg-disk, sans udiskie", () => {
    const stdout = execFileSync(setupScript, ['--only', 'services', '--dry-run'], { encoding: 'utf8' });
    assert.match(stdout, /systemctl --user enable hdg-disk-agent\.service/);
    for (const file of [setupScript, join(pkgDir, 'optional-desktop.txt'), join(repoRoot, '.config/hypr/programs.lua')])
        assert.doesNotMatch(readFileSync(file, 'utf8'), /udiskie/, file);
});

test('la réception depuis le téléphone est installée et activée avec les outils hdg', () => {
    assert.ok(parsePkgFile(join(pkgDir, 'hdg-tools.txt')).includes('hdg-share'));
    const stdout = execFileSync(setupScript, ['--only', 'services', '--dry-run'], { encoding: 'utf8' });
    assert.match(stdout, /systemctl --user enable hdg-share-agent\.service/);
});

test('la clé fournie est celle dont setup.sh signe localement l’empreinte', () => {
    const home = mkdtempSync(join(tmpdir(), 'hdg-hyprland-gpg-'));
    try {
        const args = ['--homedir', home, '--show-keys', '--with-colons', join(installDir, 'hdg.asc')];
        const keys = execFileSync('gpg', args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });
        const fingerprints = [...keys.matchAll(/^fpr:+([0-9A-F]{40}):/gm)].map((match) => match[1]);
        const [, pinned] = readFileSync(join(installDir, 'lib.sh'), 'utf8').match(/HDG_KEY_FINGERPRINT="(.*)"/);
        assert.deepEqual(fingerprints, [pinned]);
    } finally {
        rmSync(home, { recursive: true, force: true });
    }
});

test("agent-ws n'est installé que sur demande explicite, dans tous les modes", () => {
    const modes = [['--yes', '--dm', 'none'], ['--minimal'], ['--only', 'packages']];
    const run = (args) => execFileSync(setupScript, [...args, '--dry-run'], { encoding: 'utf8' });
    for (const mode of modes) {
        for (const extra of [[], ['--with-optional-desktop', '--with-optional-apps'], ['--no-agent-ws']])
            assert.doesNotMatch(run([...mode, ...extra]), /agent-ws/, [...mode, ...extra].join(' '));
        assert.match(run([...mode, '--with-agent-ws']), /\[DRY-RUN\][^\n]*agent-ws/, mode.join(' '));
    }
    for (const file of readdirSync(pkgDir))
        assert.doesNotMatch(readFileSync(join(pkgDir, file), 'utf8'), /agent-ws/, file);
});

test("l'assistant interactif propose agent-ws avec « non » par défaut", () => {
    const run = (args, input) =>
        spawnSync(setupScript, ['--dm', 'none', '--dry-run', ...args], { encoding: 'utf8', input }).stdout;

    const byDefault = run([], '\n\n\n\n');
    assert.match(byDefault, /agent-ws \(agents IA\) +: non/);
    assert.match(byDefault, /Simulation terminée/);
    assert.doesNotMatch(byDefault, /pacman -S .*agent-ws/);

    assert.match(run([], '\n\no\n\n'), /agent-ws \(agents IA\) +: oui[\s\S]*pacman -S .*agent-ws/);
    // Avec l'option, la question n'est plus posée : une réponse de moins.
    assert.match(run(['--with-agent-ws'], '\n\n\n'), /agent-ws \(agents IA\) +: oui[\s\S]*Simulation terminée/);
});

// Exécute réellement 02-packages.sh sur un faux pacman.conf, avec de faux curl, pacman et sudo.
// `failing` : commande sudo à mettre en échec ; `online` : le dépôt [hdg] répond ; `synced` : sa base
// est déjà là. La copie de lib.sh accepte tout système : la CI tourne sous Ubuntu.
const PACMAN_CONF = '[options]\nArchitecture = auto\n\n[extra]\nInclude = /etc/pacman.d/mirrorlist\n';
const HDG_SECTION = '\n[hdg]\nSigLevel = Required DatabaseOptional\nServer = https://hdg-zero.github.io/hdg-pacman/$arch\n';

function runPackagesStep({ conf = PACMAN_CONF, online = true, synced = false, failing = '', env = {} } = {}) {
    const dir = mkdtempSync(join(tmpdir(), 'hdg-hyprland-step-'));
    const [bin, calls, confFile] = ['bin', 'calls', 'pacman.conf'].map((name) => join(dir, name));
    try {
        mkdirSync(bin);
        writeFileSync(calls, '');
        writeFileSync(confFile, conf);
        cpSync(installDir, join(dir, 'install'), { recursive: true });
        appendFileSync(
            join(dir, 'install', 'lib.sh'),
            `\nrequire_arch_linux() { :; }\nrequire_non_root() { :; }\nPACMAN_CONF='${confFile}'\n`
        );
        const stub = (name, body) => writeFileSync(join(bin, name), `#!/bin/bash\n${body}\n`, { mode: 0o755 });
        stub('curl', `exit ${online ? 0 : 22}`);
        stub('pacman', synced ? 'echo hdg hdg-audio 1-1' : 'exit 1');
        stub('pacman-conf', String.raw`sed -n 's/^\[\(.*\)\]$/\1/p' "$2"`);
        stub(
            'sudo',
            `printf '%s\\n' "$*" >> '${calls}'
[ -n '${failing}' ] && [[ "$*" == *'${failing}'* ]] && exit 1
case "$1" in cp|tee) "$@" ;; esac`
        );
        const result = spawnSync(join(dir, 'install', 'steps', '02-packages.sh'), [], {
            encoding: 'utf8',
            env: {
                ...process.env,
                PATH: `${bin}:${process.env.PATH}`,
                DRY_RUN: '0',
                SKIP_AUR: '1',
                INSTALL_OPTIONAL_DESKTOP: '0',
                INSTALL_OPTIONAL_APPS: '0',
                INSTALL_AGENT_WS: '0',
                ...env,
            },
        });
        return {
            status: result.status,
            output: result.stdout + result.stderr,
            conf: readFileSync(confFile, 'utf8'),
            backups: readdirSync(dir).filter((name) => name.startsWith('pacman.conf.bak.')),
            // Sans l'installation des paquets officiels, qui vient toujours en premier.
            pacman: readFileSync(calls, 'utf8').match(/^pacman .*/gm).slice(1),
        };
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
}

const SYNC = 'pacman -Syu --noconfirm';
const INSTALL_AUDIO = 'pacman -S --needed --noconfirm hdg-audio';

test('02-packages.sh ajoute le dépôt [hdg] une seule fois, puis installe les applications', () => {
    const first = runPackagesStep();
    assert.equal(first.status, 0, first.output);
    assert.equal(first.conf, PACMAN_CONF + HDG_SECTION);
    assert.equal(first.backups.length, 1);
    assert.deepEqual(first.pacman, [SYNC, INSTALL_AUDIO]);

    const second = runPackagesStep({ conf: first.conf, synced: true, env: { INSTALL_AGENT_WS: '1' } });
    assert.equal(second.status, 0, second.output);
    assert.equal(second.conf, first.conf);
    assert.deepEqual(second.backups, []);
    assert.deepEqual(second.pacman, [`${INSTALL_AUDIO} agent-ws`]);
});

test("un dépôt [hdg] injoignable, une clé refusée ou un paquet en échec n'arrêtent pas l'installation", () => {
    const cases = [
        // Rien n'est ajouté à pacman.conf : une section inutilisable bloquerait les mises à jour.
        [{ online: false }, PACMAN_CONF, []],
        [{ failing: 'pacman-key --add' }, PACMAN_CONF, []],
        [{ failing: 'pacman-key --lsign-key' }, PACMAN_CONF, []],
        [{ failing: SYNC }, PACMAN_CONF + HDG_SECTION, [SYNC]],
        [{ failing: INSTALL_AUDIO }, PACMAN_CONF + HDG_SECTION, [SYNC, INSTALL_AUDIO]],
    ];
    for (const [options, conf, pacman] of cases) {
        const result = runPackagesStep(options);
        assert.equal(result.status, 0, result.output);
        assert.match(result.output, /touches de volume restent sans effet/);
        assert.equal(result.conf, conf);
        assert.deepEqual(result.pacman, pacman);
    }
});

test('setup.sh --only dotfiles est idempotent et sauvegarde les fichiers existants', () => {
    const tempHome = mkdtempSync(join(tmpdir(), 'hdg-hyprland-test-'));
    const tempConfig = join(tempHome, '.config');
    try {
        mkdirSync(tempConfig, { recursive: true });
        writeFileSync(join(tempHome, '.bashrc'), '# ancien bashrc\n', 'utf8');
        mkdirSync(join(tempConfig, 'kitty'), { recursive: true });
        writeFileSync(join(tempConfig, 'kitty', 'kitty.conf'), '# ancien kitty\n', 'utf8');
        // Dossier créé par `hdg-files --set-portal`.
        const portalConf = join('xdg-desktop-portal', 'hyprland-portals.conf');
        mkdirSync(join(tempConfig, 'xdg-desktop-portal'));
        writeFileSync(join(tempConfig, portalConf), '# ancien portail\n', 'utf8');

        const env = { ...process.env, HOME: tempHome, XDG_CONFIG_HOME: tempConfig };

        // Simulation : rien ne doit être modifié.
        const dryOut = execFileSync(setupScript, ['--only', 'dotfiles', '--dry-run'], {
            encoding: 'utf8',
            env,
        });
        assert.match(dryOut, /DRY-RUN/);
        assert.equal(lstatSync(join(tempHome, '.bashrc')).isSymbolicLink(), false);

        // Exécution réelle : liens créés + sauvegardes .bak.*.
        execFileSync(setupScript, ['--only', 'dotfiles'], { encoding: 'utf8', env });

        for (const dir of ['hypr', 'kitty', 'quickshell', 'uwsm', 'xdg-desktop-portal']) {
            const dest = join(tempConfig, dir);
            assert.equal(lstatSync(dest).isSymbolicLink(), true, `${dest} devrait être un lien`);
            assert.equal(readlinkSync(dest), join(repoRoot, '.config', dir));
        }

        const starshipDest = join(tempConfig, 'starship.toml');
        assert.equal(lstatSync(starshipDest).isSymbolicLink(), true);
        assert.equal(readlinkSync(starshipDest), join(repoRoot, '.config', 'starship.toml'));

        const bashrcDest = join(tempHome, '.bashrc');
        assert.equal(lstatSync(bashrcDest).isSymbolicLink(), true);
        assert.equal(readlinkSync(bashrcDest), join(repoRoot, '.bashrc'));

        const homeBackupsBefore = readdirSync(tempHome).filter((f) => f.startsWith('.bashrc.bak.'));
        const cfgBackupsBefore = readdirSync(tempConfig).filter((f) => f.startsWith('kitty.bak.'));
        assert.equal(homeBackupsBefore.length, 1);
        assert.equal(cfgBackupsBefore.length, 1);
        const portalBackups = readdirSync(tempConfig).filter((f) => f.startsWith('xdg-desktop-portal.bak.'));
        assert.equal(portalBackups.length, 1);
        assert.equal(
            readFileSync(join(tempConfig, portalBackups[0], 'hyprland-portals.conf'), 'utf8'),
            '# ancien portail\n'
        );

        // Seconde exécution : idempotence, aucune nouvelle sauvegarde.
        const secondOut = execFileSync(setupScript, ['--only', 'dotfiles'], {
            encoding: 'utf8',
            env,
        });
        assert.match(secondOut, /déjà lié/);
        assert.deepEqual(
            readdirSync(tempHome).filter((f) => f.startsWith('.bashrc.bak.')),
            homeBackupsBefore
        );
        assert.deepEqual(
            readdirSync(tempConfig).filter((f) => f.startsWith('kitty.bak.')),
            cfgBackupsBefore
        );
    } finally {
        rmSync(tempHome, { recursive: true, force: true });
    }
});

test('le portail garde la capture à Hyprland et GTK en repli du sélecteur hdg-files', () => {
    // Ce fichier remplace celui du système : sans « default », la capture d'écran se perdrait.
    const conf = parsePkgFile(join(repoRoot, '.config/xdg-desktop-portal/hyprland-portals.conf'));
    assert.deepEqual(conf, [
        '[preferred]',
        'default=hyprland;gtk',
        'org.freedesktop.impl.portal.FileChooser=hdg-files;gtk',
    ]);
    const core = parsePkgFile(join(pkgDir, 'official-core.txt'));
    for (const pkg of ['xdg-desktop-portal', 'xdg-desktop-portal-hyprland', 'xdg-desktop-portal-gtk'])
        assert.ok(core.includes(pkg), `${pkg} absent`);

    // La règle flottante vise le sélecteur, pas la fenêtre principale de hdg-files.
    const rules = readFileSync(join(repoRoot, '.config/hypr/hyprland.lua'), 'utf8');
    const [, luaClass] = rules.match(/name = "float-system-utilities",\s*match = \{\s*class = "([^"]+)"/);
    const floating = new RegExp(luaClass.replaceAll('\\\\', '\\'));
    assert.match('io.github.hdg_zero.Files.Portal', floating);
    assert.match('xdg-desktop-portal-gtk', floating);
    assert.doesNotMatch('io.github.hdg_zero.Files', floating);
});

test('aucun chemin absolu utilisateur en dur dans setup.sh et install/', () => {
    const filesToCheck = [
        setupScript,
        join(installDir, 'lib.sh'),
        ...readdirSync(join(installDir, 'steps')).map((f) => join(installDir, 'steps', f)),
        ...readdirSync(pkgDir).map((f) => join(pkgDir, f)),
    ];

    for (const file of filesToCheck) {
        const src = readFileSync(file, 'utf8');
        assert.equal(/\/(home|Projets)\//.test(src), false, `Chemin absolu interdit dans ${file}`);
    }
});

test('profiles/default.lua est générique et monitors.lua priorise profiles/local.lua', () => {
    const defaultProfile = readFileSync(
        join(repoRoot, '.config/hypr/profiles/default.lua'),
        'utf8'
    );
    assert.equal(/2880x1800/.test(defaultProfile), false);
    assert.equal(/Xiaomi/.test(defaultProfile), false);
    assert.match(defaultProfile, /preferred/);

    const monitorsLua = readFileSync(join(repoRoot, '.config/hypr/monitors.lua'), 'utf8');
    const localIdx = monitorsLua.indexOf('"profiles.local"');
    const defaultIdx = monitorsLua.indexOf('"profiles.default"');
    assert.ok(localIdx !== -1, 'monitors.lua doit charger profiles.local');
    assert.ok(defaultIdx !== -1, 'monitors.lua doit charger profiles.default');
    assert.ok(localIdx < defaultIdx, 'profiles.local doit être prioritaire sur profiles.default');
});
