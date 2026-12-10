const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInNewContext } = require('node:vm');
const { test } = require('node:test');
const assert = require('node:assert/strict');

const metrics = {};
runInNewContext(
    readFileSync(join(__dirname, '../.config/quickshell/bar/SystemMetrics.js'), 'utf8')
        .replace(/^\.pragma library\s*/, ''),
    metrics
);

const host = value => structuredClone(value);

test('parseCpuStat calcule le pourcentage CPU sur deux lectures /proc/stat', () => {
    assert.deepEqual(
        host(metrics.parseCpuStat('', 0, 0)),
        { usage: null, total: 0, idle: 0, valid: false }
    );

    const first = metrics.parseCpuStat('cpu  100 0 50 800 50 0 0 0 0 0\ncpu0 50 0 25 400\n', 0, 0);
    assert.equal(first.valid, true);
    assert.equal(first.usage, null);
    assert.equal(first.total, 1000);
    assert.equal(first.idle, 850);

    // +50 user, +50 idle => totalDelta = 100, idleDelta = 50 => 50 %
    const second = metrics.parseCpuStat('cpu  150 0 50 850 50 0 0 0 0 0\n', first.total, first.idle);
    assert.equal(second.valid, true);
    assert.equal(second.usage, 50);
    assert.equal(second.total, 1100);
    assert.equal(second.idle, 900);
});

test('parseMemInfo extrait MemTotal et MemAvailable et formate en Go', () => {
    assert.equal(metrics.parseMemInfo('').valid, false);
    const sample = [
        'MemTotal:       16777216 kB', // 16.0 GiB
        'MemFree:         2000000 kB',
        'MemAvailable:    4194304 kB', // 4.0 GiB => used = 12.0 GiB (75 %)
    ].join('\n');

    assert.deepEqual(host(metrics.parseMemInfo(sample)), {
        percent: 75,
        usedGb: '12.0',
        totalGb: '16.0',
        valid: true,
    });
});

test('parseNetDev exclut lo et les tunnels VPN du cumul global tout en isolant l\'interface cible', () => {
    const sample = [
        'Inter-|   Receive                                                |  Transmit',
        ' face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets',
        '    lo: 9999999   100    0    0    0     0          0         0  9999999   100',
        'wlan0:  1000      10    0    0    0     0          0         0   2000      20',
        'enp4s0:  500       5    0    0    0     0          0         0    250       2',
        '  tun0: 1000      10    0    0    0     0          0         0   2000      20',
        'wg0-mullvad: 800   8    0    0    0     0          0         0   1600      16',
        'docker0: 300       3    0    0    0     0          0         0    300       3',
    ].join('\n');

    assert.deepEqual(host(metrics.parseNetDev(sample, 'wlan0')), {
        allRx: 1500,
        allTx: 2250,
        ifaceRx: 1000,
        ifaceTx: 2000,
    });
    assert.deepEqual(host(metrics.parseNetDev(sample, 'wg0-mullvad')), {
        allRx: 1500,
        allTx: 2250,
        ifaceRx: 800,
        ifaceTx: 1600,
    });
    assert.deepEqual(host(metrics.parseNetDev('', 'wlan0')), {
        allRx: 0,
        allTx: 0,
        ifaceRx: 0,
        ifaceTx: 0,
    });
});
