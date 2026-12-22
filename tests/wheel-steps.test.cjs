const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInNewContext } = require('node:vm');
const { test } = require('node:test');
const assert = require('node:assert/strict');

const wheel = {};
runInNewContext(readFileSync(join(__dirname,
    '../.config/quickshell/components/WheelSteps.js'), 'utf8')
    .replace(/^\.pragma library\s*/, ''), wheel);

const total = (state, deltas) => deltas.reduce((sum, delta, i) => sum + wheel.consume(state, delta, i * 10), 0);

test('un cran de souris vaut un pas, dans les deux sens', () => {
    const state = { sum: 0, time: 0 };
    assert.equal(wheel.consume(state, 120, 0), 1);
    assert.equal(wheel.consume(state, -120, 10), -1);
    assert.equal(wheel.consume(state, 240, 20), 2);
});

test('les petites valeurs du pavé tactile se cumulent jusqu\'au cran', () => {
    const state = { sum: 0, time: 0 };
    assert.equal(total(state, Array(7).fill(15)), 0);
    assert.equal(wheel.consume(state, 15, 80), 1);
    assert.equal(total({ sum: 0, time: 0 }, Array(40).fill(15)), 5);
});

test('un geste inversé ou repris après une pause repart de zéro', () => {
    const state = { sum: 0, time: 0 };
    wheel.consume(state, 100, 0);
    assert.equal(wheel.consume(state, -30, 10), 0);
    assert.equal(state.sum, -30);
    wheel.consume(state, -80, 20);
    assert.equal(wheel.consume(state, -20, 1000), 0);
    assert.equal(state.sum, -20);
});
