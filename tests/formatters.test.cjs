const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInNewContext } = require('node:vm');
const { test } = require('node:test');
const assert = require('node:assert/strict');

const fmt = {};
runInNewContext(
    readFileSync(join(__dirname, '../.config/quickshell/components/Formatters.js'), 'utf8')
        .replace(/^\.pragma library\s*/, ''),
    fmt
);

test('formatUptime gère les minutes, heures avec zéro initial, jours et invalides', () => {
    assert.equal(fmt.formatUptime(-1), 'N/A');
    assert.equal(fmt.formatUptime(NaN), 'N/A');
    assert.equal(fmt.formatUptime(0), '0 min');
    assert.equal(fmt.formatUptime(840), '14 min');
    assert.equal(fmt.formatUptime(3600 * 12 + 5 * 60), '12 h 05');
    assert.equal(fmt.formatUptime(86400 * 2 + 3600 * 4 + 9 * 60), '2 j 04 h 09');
});

test('formatDuration formate l\'autonomie batterie proprement', () => {
    assert.equal(fmt.formatDuration(0), '');
    assert.equal(fmt.formatDuration(-5), '');
    assert.equal(fmt.formatDuration(45), '< 1 min');
    assert.equal(fmt.formatDuration(1500), '25 min');
    assert.equal(fmt.formatDuration(3 * 3600 + 7 * 60), '3 h 07');
});

test('formatMediaTime formate m:ss et h:mm:ss', () => {
    assert.equal(fmt.formatMediaTime(-3), '0:00');
    assert.equal(fmt.formatMediaTime(5), '0:05');
    assert.equal(fmt.formatMediaTime(192), '3:12');
    assert.equal(fmt.formatMediaTime(3665), '1:01:05');
});

test('formatWatts formate la puissance ou retourne vide si nulle', () => {
    assert.equal(fmt.formatWatts(0.01), '');
    assert.equal(fmt.formatWatts(NaN), '');
    assert.equal(fmt.formatWatts(-14.26), '14,3 W');
    assert.equal(fmt.formatWatts(45.0), '45,0 W');
});

test('buildCalendarCells démarre le lundi et ne marque aujourd\'hui que sur le mois courant', () => {
    // 1er janvier 2026 est un jeudi -> 3 cases vides (L, M, M) avant le 1er
    const jan = fmt.buildCalendarCells(2026, 0, 2026, 0, 15);
    assert.equal(jan[0].day, 0);
    assert.equal(jan[1].day, 0);
    assert.equal(jan[2].day, 0);
    assert.equal(jan[3].day, 1);
    assert.equal(jan.length, 3 + 31);
    assert.equal(jan.find(c => c.day === 15).isToday, true);

    // Autre mois / année : aucun jour marqué isToday
    const feb2024 = fmt.buildCalendarCells(2024, 1, 2026, 1, 15);
    assert.equal(feb2024.filter(c => c.day > 0).length, 29);
    assert.equal(feb2024.some(c => c.isToday), false);
});
