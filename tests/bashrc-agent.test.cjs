const { chmodSync, mkdtempSync, readFileSync, rmSync, writeFileSync } = require('node:fs');
const { spawnSync } = require('node:child_process');
const { tmpdir } = require('node:os');
const { join } = require('node:path');
const { test } = require('node:test');
const assert = require('node:assert/strict');

const bashrc = join(__dirname, '../.bashrc');
const tag = sign => `hyprctl dispatch hl.dsp.window.tag({ tag = "${sign}agent-ws", window = "pid:42" })`;

/** Lance une commande dans un Bash interactif, avec de faux programmes qui notent leurs appels. */
function run(command, { programs = ['agent-ia-enter', 'ai'], env = { KITTY_PID: '42' }, body = 'exit 3' } = {}) {
    const dir = mkdtempSync(join(tmpdir(), 'bashrc-'));
    const calls = join(dir, 'calls');
    writeFileSync(calls, '');
    for (const name of ['hyprctl', ...programs]) {
        writeFileSync(join(dir, name),
            `#!/bin/bash\necho "${name} $*" >>"${calls}"\n${name === 'hyprctl' ? '' : body}\n`);
        chmodSync(join(dir, name), 0o755);
    }
    try {
        const { status } = spawnSync('bash', ['--rcfile', bashrc, '-i', '-c', command], {
            env: { HOME: dir, PATH: `${dir}:/usr/bin:/bin`, ...env }, encoding: 'utf8',
        });
        return { status, calls: readFileSync(calls, 'utf8').trim().split('\n') };
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
}

test('le terminal est marqué pendant agent-ia-enter et ai, arguments et code de retour conservés', () => {
    for (const name of ['agent-ia-enter', 'ai']) {
        const result = run(`${name} -- ls "a b"`);
        assert.deepEqual(result.calls, [tag('+'), `${name} -- ls a b`, tag('-')]);
        assert.equal(result.status, 3);
    }
});

test('la marque est retirée après une interruption', () => {
    const { calls } = run('agent-ia-enter', { body: 'kill -INT "$PPID"; kill -INT $$' });
    assert.equal(calls.at(-1), tag('-'));
});

test('hors de Kitty, la commande est lancée telle quelle', () => {
    assert.deepEqual(run('agent-ia-enter', { env: {} }).calls, ['agent-ia-enter']);
});

test('sans agent-ws, aucune fonction ne porte ces noms', () => {
    assert.notEqual(run('declare -F ai agent-ia-enter', { programs: [] }).status, 0);
});
