.pragma library

function buildApplicationIndex(list) {
    if (!list) return [];
    var result = [];
    for (var i = 0; i < list.length; i++) {
        var app = list[i];
        if (!app) continue;
        var displayName = app.name || "";
        result.push({
            app: app,
            key: app.id || displayName,
            displayName: displayName,
            name: displayName.toLowerCase(),
            comment: (app.comment || "").toLowerCase(),
            exec: (app.execString || app.command || "").toString().toLowerCase(),
            id: (app.id || "").toLowerCase()
        });
    }
    return result;
}

function filterAndSortApps(index, searchQuery, history) {
    if (!index) return [];
    var q = (searchQuery || "").toLowerCase().trim();
    var hist = history || {};
    var res = index.filter(function(entry) {
        return !q || entry.name.indexOf(q) !== -1 || entry.comment.indexOf(q) !== -1
            || entry.exec.indexOf(q) !== -1 || entry.id.indexOf(q) !== -1;
    });
    res.sort(function(a, b) {
        var countA = hist[a.key] || 0;
        var countB = hist[b.key] || 0;
        if (q) {
            var startsA = a.name.indexOf(q) === 0;
            var startsB = b.name.indexOf(q) === 0;
            if (startsA !== startsB) return startsA ? -1 : 1;
            if (countA !== countB) return countB - countA;
            return a.name.localeCompare(b.name);
        }
        if (countA !== countB) return countB - countA;
        return a.displayName.localeCompare(b.displayName);
    });
    return res.map(function(entry) { return entry.app; });
}

function readCmdEntry(raw) {
    if (typeof raw === "number") {
        return { count: raw, last: 0 };
    }
    if (raw && typeof raw === "object") {
        return {
            count: typeof raw.count === "number" ? raw.count : 0,
            last: typeof raw.last === "number" ? raw.last : 0
        };
    }
    return { count: 0, last: 0 };
}

function computeTopCommands(cmdHistory, commandString, limit) {
    var entries = [];
    if (cmdHistory) {
        for (var k in cmdHistory) {
            if (Object.prototype.hasOwnProperty.call(cmdHistory, k) && k && k.trim() !== "") {
                var parsed = readCmdEntry(cmdHistory[k]);
                entries.push({ command: k, count: parsed.count, last: parsed.last });
            }
        }
    }

    var filter = (commandString || "").toLowerCase();
    if (filter) {
        entries = entries.filter(function(item) {
            return item.command.toLowerCase().indexOf(filter) !== -1;
        });
    }

    entries.sort(function(a, b) {
        if (b.count !== a.count) return b.count - a.count;
        if (b.last !== a.last) return b.last - a.last;
        return a.command.localeCompare(b.command);
    });

    return entries.slice(0, limit || 5).map(function(item) {
        return { command: item.command, count: item.count };
    });
}

function pruneCmdHistory(cmdHistory, maxEntries, protectedKey) {
    var cap = (typeof maxEntries === "number" && maxEntries > 0) ? Math.floor(maxEntries) : 100;
    var hasProtected = !!(protectedKey && cmdHistory && Object.prototype.hasOwnProperty.call(cmdHistory, protectedKey));
    var protectedEntry = hasProtected ? readCmdEntry(cmdHistory[protectedKey]) : null;

    var entries = [];
    if (cmdHistory) {
        for (var k in cmdHistory) {
            if (Object.prototype.hasOwnProperty.call(cmdHistory, k) && k && k.trim() !== "") {
                if (hasProtected && k === protectedKey) continue;
                var parsed = readCmdEntry(cmdHistory[k]);
                entries.push({ command: k, count: parsed.count, last: parsed.last });
            }
        }
    }
    entries.sort(function(a, b) {
        if (b.count !== a.count) return b.count - a.count;
        if (b.last !== a.last) return b.last - a.last;
        return a.command.localeCompare(b.command);
    });
    var pruned = {};
    var otherCap = hasProtected ? Math.max(0, cap - 1) : cap;
    var limit = Math.min(otherCap, entries.length);
    for (var i = 0; i < limit; i++) {
        pruned[entries[i].command] = { count: entries[i].count, last: entries[i].last };
    }
    if (hasProtected) {
        pruned[protectedKey] = { count: protectedEntry.count, last: protectedEntry.last };
    }
    return pruned;
}

function recordCommand(cmdHistory, command, now, maxEntries) {
    var targetCmd = (command !== undefined && command !== null) ? command.toString().trim() : "";
    var updated = cmdHistory ? Object.assign({}, cmdHistory) : {};
    if (!targetCmd) return pruneCmdHistory(updated, maxEntries);
    var existing = readCmdEntry(updated[targetCmd]);
    updated[targetCmd] = {
        count: existing.count + 1,
        last: (typeof now === "number" && now > 0) ? now : Date.now()
    };
    return pruneCmdHistory(updated, maxEntries, targetCmd);
}

function parseExecString(execString) {
    if (!execString || typeof execString !== "string") return [];
    var tokens = [];
    var current = "";
    var inToken = false;
    var quote = "";
    var escaped = false;

    for (var i = 0; i < execString.length; i++) {
        var ch = execString.charAt(i);
        if (escaped) {
            current += ch;
            escaped = false;
            inToken = true;
            continue;
        }
        if (quote === "'") {
            if (ch === "'") {
                quote = "";
            } else {
                current += ch;
                inToken = true;
            }
            continue;
        }
        if (quote === '"') {
            if (ch === '"') {
                quote = "";
            } else if (ch === "\\") {
                escaped = true;
            } else {
                current += ch;
                inToken = true;
            }
            continue;
        }
        if (ch === "\\") {
            escaped = true;
            inToken = true;
            continue;
        }
        if (ch === "'" || ch === '"') {
            quote = ch;
            inToken = true;
            continue;
        }
        if (/\s/.test(ch)) {
            if (inToken) {
                tokens.push(current);
                current = "";
                inToken = false;
            }
            continue;
        }
        current += ch;
        inToken = true;
    }
    if (inToken) {
        tokens.push(current);
    }

    var fieldCodeRe = /^%[fFuUdDnNickvm]$/;
    var argv = [];
    for (var j = 0; j < tokens.length; j++) {
        var tok = tokens[j];
        if (fieldCodeRe.test(tok)) continue;
        argv.push(tok.replace(/%%/g, "%"));
    }
    return argv;
}
