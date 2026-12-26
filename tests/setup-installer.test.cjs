const { execFileSync } = require('node:child_process');
const {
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
