const { execFileSync, spawnSync } = require('node:child_process');
const { createHash } = require('node:crypto');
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
    assert.equal(tools.length, 4);
    for (const line of tools) assert.match(line, /^hdg-[a-z]+ packaging(\/arch)?$/);

    const full = execFileSync(setupScript, ['--yes', '--dm', 'none', '--dry-run'], { encoding: 'utf8' });
    for (const line of tools) {
        const [name, dir] = line.split(' ');
        assert.ok(full.includes(`hdg-zero/${name}.git -> cd ${dir} -> makepkg`), `${name} absent`);
    }
    assert.match(full, /disable --now bluetooth\.service[\s\S]*enable --now hdg-bluetooth\.service/);

    const minimal = execFileSync(setupScript, ['--minimal', '--dry-run'], { encoding: 'utf8' });
    assert.doesNotMatch(minimal, /makepkg.*hdg-|hdg-zero\/.*makepkg/);
});

test("le montage automatique vient de l'agent de hdg-disk, sans udiskie", () => {
    const stdout = execFileSync(setupScript, ['--only', 'services', '--dry-run'], { encoding: 'utf8' });
    assert.match(stdout, /systemctl --user enable hdg-disk-agent\.service/);
    for (const file of [setupScript, join(pkgDir, 'optional-desktop.txt'), join(repoRoot, '.config/hypr/programs.lua')])
        assert.doesNotMatch(readFileSync(file, 'utf8'), /udiskie/, file);
});

test('hdg-audio est installé dans tous les modes, après vérification de sa somme de contrôle', () => {
    // PATH sans pacman : le résultat ne dépend pas des paquets de la machine.
    const bin = mkdtempSync(join(tmpdir(), 'hdg-hyprland-bin-'));
    try {
        for (const tool of ['bash', 'cat', 'dirname', 'id', 'sed']) {
            symlinkSync(execFileSync('/bin/sh', ['-c', `command -v ${tool}`], { encoding: 'utf8' }).trim(), join(bin, tool));
        }
        for (const desktop of ['0', '1']) {
            const out = execFileSync(join(installDir, 'steps', '02-packages.sh'), ['--dry-run'], {
                encoding: 'utf8',
                env: { ...process.env, PATH: bin, INSTALL_OPTIONAL_DESKTOP: desktop },
            });
            assert.match(
                out,
                /hdg-audio\/releases\/latest\/download\/.*SHA256SUMS.*sha256sum --check[\s\S]*pacman -U .*hdg-audio-x86_64\.pkg\.tar\.zst/
            );
        }
    } finally {
        rmSync(bin, { recursive: true, force: true });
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
    assert.doesNotMatch(byDefault, /releases\/latest\/download\/.*agent-ws/);

    assert.match(run([], '\n\no\n\n'), /agent-ws \(agents IA\) +: oui[\s\S]*pacman -U .*agent-ws-any/);
    // Avec l'option, la question n'est plus posée : une réponse de moins.
    assert.match(run(['--with-agent-ws'], '\n\n\n'), /agent-ws \(agents IA\) +: oui[\s\S]*Simulation terminée/);
});

// Exécute réellement 02-packages.sh, avec de faux pacman, sudo et curl. `releases` donne, pour chaque
// outil, le contenu du paquet et la somme publiée ; un outil absent simule un téléchargement en échec.
// La copie de lib.sh accepte tout système : la CI tourne sous Ubuntu.
function runPackagesStep(releases, env = {}) {
    const dir = mkdtempSync(join(tmpdir(), 'hdg-hyprland-step-'));
    const bin = join(dir, 'bin');
    const calls = join(dir, 'calls');
    try {
        mkdirSync(bin);
        mkdirSync(join(dir, 'tmp'));
        writeFileSync(calls, '');
        cpSync(installDir, join(dir, 'install'), { recursive: true });
        appendFileSync(join(dir, 'install', 'lib.sh'), '\nrequire_arch_linux() { :; }\nrequire_non_root() { :; }\nrequire_network() { :; }\n');
        for (const [name, { content, sums }] of Object.entries(releases)) {
            mkdirSync(join(dir, name));
            const file = { 'hdg-audio': 'hdg-audio-x86_64.pkg.tar.zst', 'agent-ws': 'agent-ws-any.pkg.tar.zst' }[name];
            const digest = createHash('sha256').update(content).digest('hex');
            writeFileSync(join(dir, name, file), content);
            writeFileSync(join(dir, name, 'SHA256SUMS'), sums ?? `${digest}  ${file}\n`);
        }
        const stub = (name, body) => writeFileSync(join(bin, name), `#!/bin/bash\n${body}\n`, { mode: 0o755 });
        stub('pacman', 'exit 1');
        stub('sudo', `[ "$1" = -v ] && exit 0\nprintf '%s\\n' "$*" >> '${calls}'`);
        stub(
            'curl',
            `while [ "$#" -gt 0 ]; do
  case "$1" in
    --output-dir) out="$2"; shift ;;
    https://github.com/hdg-zero/*) name="\${1#https://github.com/hdg-zero/}"; name="\${name%%/*}"
      cp "${dir}/$name/\${1##*/}" "$out/" 2>/dev/null || exit 22 ;;
  esac
  shift
done`
        );
        const result = spawnSync(join(dir, 'install', 'steps', '02-packages.sh'), [], {
            encoding: 'utf8',
            env: {
                ...process.env,
                PATH: `${bin}:${process.env.PATH}`,
                TMPDIR: join(dir, 'tmp'),
                DRY_RUN: '0',
                SKIP_AUR: '1',
                INSTALL_OPTIONAL_DESKTOP: '0',
                INSTALL_OPTIONAL_APPS: '0',
                INSTALL_AGENT_WS: '0',
                ...env,
            },
        });
        const installed = readFileSync(calls, 'utf8').match(/pacman -U .*/g) ?? [];
        return {
            status: result.status,
            output: result.stdout + result.stderr,
            installed: installed.map((line) => line.replace(/ \S*\//, ' ')),
            leftovers: readdirSync(join(dir, 'tmp')),
        };
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
}

const HDG_AUDIO_INSTALL = 'pacman -U --needed --noconfirm hdg-audio-x86_64.pkg.tar.zst';
const AGENT_WS_INSTALL = 'pacman -U --needed --noconfirm agent-ws-any.pkg.tar.zst';
const audio = { content: 'audio' };

test('02-packages.sh installe les paquets publiés quand leur somme est correcte', () => {
    const without = runPackagesStep({ 'hdg-audio': audio, 'agent-ws': { content: 'agent' } });
    assert.equal(without.status, 0, without.output);
    assert.deepEqual(without.installed, [HDG_AUDIO_INSTALL]);
    assert.doesNotMatch(without.output, /agent-ws/);

    const both = runPackagesStep({ 'hdg-audio': audio, 'agent-ws': { content: 'agent' } }, { INSTALL_AGENT_WS: '1' });
    assert.equal(both.status, 0, both.output);
    assert.deepEqual(both.installed, [HDG_AUDIO_INSTALL, AGENT_WS_INSTALL]);
    assert.deepEqual(both.leftovers, []);
});

test("un échec de téléchargement ou de somme de contrôle n'installe rien et ne bloque rien", () => {
    const wrongSum = `${'0'.repeat(64)}  `;
    const cases = [
        ['agent-ws', undefined, /Échec du téléchargement de agent-ws/],
        ['agent-ws', { content: 'x', sums: `${wrongSum}agent-ws-any.pkg.tar.zst\n` }, /Somme de contrôle de agent-ws incorrecte/],
        ['agent-ws', { content: 'x', sums: `${wrongSum}autre.pkg.tar.zst\n` }, /Somme de contrôle de agent-ws incorrecte/],
        ['hdg-audio', undefined, /touches de volume resteront sans effet/],
        ['hdg-audio', { content: 'x', sums: `${wrongSum}hdg-audio-x86_64.pkg.tar.zst\n` }, /touches de volume resteront sans effet/],
    ];
    for (const [name, release, message] of cases) {
        const releases = { 'hdg-audio': audio, 'agent-ws': { content: 'agent' }, [name]: release };
        if (!release) delete releases[name];
        const { status, output, installed, leftovers } = runPackagesStep(releases, { INSTALL_AGENT_WS: '1' });
        assert.equal(status, 0, output);
        assert.match(output, message);
        assert.deepEqual(installed, [name === 'agent-ws' ? HDG_AUDIO_INSTALL : AGENT_WS_INSTALL]);
        assert.deepEqual(leftovers, []);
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
