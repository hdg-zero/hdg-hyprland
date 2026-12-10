.pragma library

function parseCpuStat(content, lastTotal, lastIdle) {
    var prevTotal = lastTotal || 0;
    var prevIdle = lastIdle || 0;
    if (!content) {
        return { usage: null, total: prevTotal, idle: prevIdle, valid: false };
    }

    var firstLine = content.split("\n")[0] || "";
    var parts = firstLine.trim().split(/\s+/);
    if (parts.length < 5 || parts[0] !== "cpu") {
        return { usage: null, total: prevTotal, idle: prevIdle, valid: false };
    }

    var user = parseInt(parts[1], 10) || 0;
    var nice = parseInt(parts[2], 10) || 0;
    var system = parseInt(parts[3], 10) || 0;
    var idle = parseInt(parts[4], 10) || 0;
    var iowait = parseInt(parts[5], 10) || 0;
    var irq = parseInt(parts[6], 10) || 0;
    var softirq = parseInt(parts[7], 10) || 0;
    var steal = parseInt(parts[8], 10) || 0;

    var total = user + nice + system + idle + iowait + irq + softirq + steal;
    var currentIdle = idle + iowait;
    var usage = null;

    if (prevTotal > 0) {
        var totalDelta = total - prevTotal;
        var idleDelta = currentIdle - prevIdle;
        if (totalDelta > 0) {
            usage = Math.max(0, Math.min(100, Math.round(((totalDelta - idleDelta) / totalDelta) * 100)));
        }
    }

    return { usage: usage, total: total, idle: currentIdle, valid: true };
}

function parseMemInfo(content) {
    if (!content) {
        return { percent: 0, usedGb: "0", totalGb: "0", valid: false };
    }

    var totalKb = 0;
    var availKb = 0;
    var lines = content.split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i];
        if (line.indexOf("MemTotal:") === 0) {
            var totalParts = line.split(/\s+/);
            totalKb = parseInt(totalParts[1], 10) || 0;
        } else if (line.indexOf("MemAvailable:") === 0) {
            var availParts = line.split(/\s+/);
            availKb = parseInt(availParts[1], 10) || 0;
        }
        if (totalKb > 0 && availKb > 0) break;
    }

    if (totalKb <= 0) {
        return { percent: 0, usedGb: "0", totalGb: "0", valid: false };
    }

    var usedKb = Math.max(0, totalKb - availKb);
    return {
        percent: Math.round((usedKb / totalKb) * 100),
        usedGb: (usedKb / (1024 * 1024)).toFixed(1),
        totalGb: (totalKb / (1024 * 1024)).toFixed(1),
        valid: true
    };
}

function isVirtualInterface(iface) {
    if (!iface) return true;
    return /^(lo|tun|tap|wg|tailscale|mullvad|docker|br-|veth|virbr|podman|cni|flannel)/.test(iface);
}

function parseNetDev(content, targetInterface) {
    var allRx = 0;
    var allTx = 0;
    var ifaceRx = 0;
    var ifaceTx = 0;
    if (!content) {
        return { allRx: 0, allTx: 0, ifaceRx: 0, ifaceTx: 0 };
    }

    var lines = content.split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim();
        var colonIdx = line.indexOf(":");
        if (colonIdx === -1) continue;

        var iface = line.substring(0, colonIdx).trim();
        var statsStr = line.substring(colonIdx + 1).trim();
        var parts = statsStr.split(/\s+/);
        if (parts.length < 9) continue;

        var rx = parseInt(parts[0], 10) || 0;
        var tx = parseInt(parts[8], 10) || 0;

        if (!isVirtualInterface(iface)) {
            allRx += rx;
            allTx += tx;
        }
        if (targetInterface && iface === targetInterface) {
            ifaceRx += rx;
            ifaceTx += tx;
        }
    }

    return { allRx: allRx, allTx: allTx, ifaceRx: ifaceRx, ifaceTx: ifaceTx };
}
