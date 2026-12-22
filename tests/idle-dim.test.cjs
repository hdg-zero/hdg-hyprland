const { test } = require('node:test');
const assert = require('node:assert/strict');
const { mkdtempSync, writeFileSync, readFileSync, existsSync } = require('node:fs');
const { execFileSync } = require('node:child_process');
const { join } = require('node:path');
const { tmpdir } = require('node:os');

const script = join(__dirname, '../.config/hypr/scripts/idle-dim.sh');

// brightnessctl simulé : luminosité sur 200, sauvegarde persistante comme le vrai.
const fakeBrightnessctl = `#!/usr/bin/env bash
cd "$FAKE_STATE"
[ -f value ] || echo 160 > value
case "$*" in
  *--save*) cp value saved; echo 20 > value ;;
  *--restore*) cp saved value ;;
  *get) cat value ;;
  *max) echo 200 ;;
esac
`;

function session() {
    const dir = mkdtempSync(join(tmpdir(), 'idle-dim-'));
    writeFileSync(join(dir, 'brightnessctl'), fakeBrightnessctl, { mode: 0o755 });
    const env = { ...process.env, PATH: `${dir}:${process.env.PATH}`, XDG_RUNTIME_DIR: dir, FAKE_STATE: dir };
    return {
        run: action => execFileSync(script, [action], { env }),
        set: value => writeFileSync(join(dir, 'value'), `${value}\n`),
        get: () => Number(readFileSync(join(dir, 'value'), 'utf8')),
        dimmed: () => existsSync(join(dir, 'idle-dim.active')),
    };
}

test('dim puis restore rétablit la luminosité initiale', () => {
    const s = session();
    s.set(160);
    s.run('dim');
    assert.equal(s.get(), 20);
    s.run('restore');
    assert.equal(s.get(), 160);
    assert.equal(s.dimmed(), false);
});

test('restore sans atténuation en cours ne rappelle pas une ancienne valeur', () => {
    const s = session();
    s.set(160);
    s.run('dim');
    s.run('restore');
    s.set(100);
    s.run('restore');
    assert.equal(s.get(), 100);
});

test('dim n\'éclaircit pas un écran déjà plus sombre que la cible', () => {
    const s = session();
    s.set(10);
    s.run('dim');
    assert.equal(s.get(), 10);
    assert.equal(s.dimmed(), false);
});
