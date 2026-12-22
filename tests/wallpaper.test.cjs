const { test } = require('node:test');
const assert = require('node:assert/strict');
const { mkdtempSync, writeFileSync, readFileSync, existsSync } = require('node:fs');
const { spawnSync } = require('node:child_process');
const { join } = require('node:path');
const { tmpdir } = require('node:os');

const script = join(__dirname, '../.config/hypr/scripts/wallpaper.sh');

// swaybg simulé : `pids` tient lieu de liste de processus, `calls` garde les lancements.
function session() {
    const dir = mkdtempSync(join(tmpdir(), 'wallpaper-'));
    const bin = (name, body) => writeFileSync(join(dir, name), `#!/usr/bin/env bash\n${body}\n`, { mode: 0o755 });
    bin('pgrep', 'cat "$FAKE_STATE/pids" 2>/dev/null');
    bin('uwsm', 'echo "$*" >> "$FAKE_STATE/calls"');
    bin('sleep', 'exit 0');
    writeFileSync(join(dir, 'a.jpg'), '');
    writeFileSync(join(dir, 'b.jpg'), '');
    const env = { ...process.env, PATH: `${dir}:${process.env.PATH}`, XDG_RUNTIME_DIR: dir, FAKE_STATE: dir };
    return {
        run: name => spawnSync(script, name ? [join(dir, name)] : [], { env, encoding: 'utf8' }).status,
        // Un pid hors limites : kill échoue sans toucher à un vrai processus.
        started: () => writeFileSync(join(dir, 'pids'), '99999999\n'),
        calls: () => existsSync(join(dir, 'calls')) ? readFileSync(join(dir, 'calls'), 'utf8').trim().split('\n') : [],
    };
}

test('lance swaybg avec l\'image demandée', () => {
    const s = session();
    assert.equal(s.run('a.jpg'), 0);
    assert.equal(s.calls().length, 1);
    assert.match(s.calls()[0], /^app -t service -- swaybg -i .*a\.jpg -m fill$/);
});

test('ne relance rien si l\'image est déjà affichée, la remplace sinon', () => {
    const s = session();
    s.run('a.jpg');
    s.started();
    assert.equal(s.run('a.jpg'), 0);
    assert.equal(s.calls().length, 1);
    assert.equal(s.run('b.jpg'), 0);
    assert.equal(s.calls().length, 2);
});

test('relance swaybg s\'il a disparu', () => {
    const s = session();
    s.run('a.jpg');
    s.run('a.jpg');
    assert.equal(s.calls().length, 2);
});

test('refuse une image absente', () => {
    const s = session();
    assert.equal(s.run('absente.jpg'), 1);
    assert.equal(s.run(), 1);
    assert.deepEqual(s.calls(), []);
});
