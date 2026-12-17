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

/**
 * Découpe une expression arithmétique en jetons typés (sans recourir à eval).
 * @param {string} expr
 * @returns {Array<{type: string, value: *}>|null}
 */
function tokenizeExpression(expr) {
    var tokens = [];
    var i = 0;
    var len = expr.length;

    while (i < len) {
        var ch = expr.charAt(i);
        if (/\s/.test(ch)) {
            i++;
            continue;
        }
        if (/[0-9.]/.test(ch)) {
            var numStr = "";
            var hasDot = false;
            while (i < len) {
                var c = expr.charAt(i);
                if (/[0-9]/.test(c)) {
                    numStr += c;
                    i++;
                } else if (c === "." && !hasDot) {
                    hasDot = true;
                    numStr += ".";
                    i++;
                } else if (c === "," && !hasDot && i + 1 < len && /[0-9]/.test(expr.charAt(i + 1))) {
                    hasDot = true;
                    numStr += ".";
                    i++;
                } else {
                    break;
                }
            }
            var parsed = Number(numStr);
            if (!isFinite(parsed) || numStr === ".") return null;
            tokens.push({ type: "num", value: parsed });
            continue;
        }
        if (/[a-zA-Z_]/.test(ch)) {
            var ident = "";
            while (i < len && /[a-zA-Z0-9_]/.test(expr.charAt(i))) {
                ident += expr.charAt(i);
                i++;
            }
            tokens.push({ type: "ident", value: ident.toLowerCase() });
            continue;
        }
        if (ch === "+" || ch === "-" || ch === "*" || ch === "/" || ch === "%" || ch === "^") {
            tokens.push({ type: "op", value: ch });
            i++;
            continue;
        }
        if (ch === "×") {
            tokens.push({ type: "op", value: "*" });
            i++;
            continue;
        }
        if (ch === "÷") {
            tokens.push({ type: "op", value: "/" });
            i++;
            continue;
        }
        if (ch === "(") {
            tokens.push({ type: "lparen", value: "(" });
            i++;
            continue;
        }
        if (ch === ")") {
            tokens.push({ type: "rparen", value: ")" });
            i++;
            continue;
        }
        if (ch === ";" || ch === ",") {
            tokens.push({ type: "sep", value: ch });
            i++;
            continue;
        }
        return null;
    }
    return tokens;
}

/**
 * Évalue une expression mathématique en toute sécurité via un parseur récursif descendant.
 * Supporte +, -, *, /, %, ^, parenthèses, constantes (pi, e, tau) et fonctions usuelles.
 * @param {string} expr
 * @returns {{ok: boolean, value?: number, formatted?: string, error?: string}}
 */
function evaluateExpression(expr) {
    var raw = (expr === undefined || expr === null) ? "" : String(expr).trim();
    if (!raw) return { ok: false, error: "" };

    var tokens = tokenizeExpression(raw);
    if (!tokens || tokens.length === 0) {
        return { ok: false, error: "Expression invalide" };
    }

    var pos = 0;
    function peek() { return pos < tokens.length ? tokens[pos] : null; }
    function consume() { return tokens[pos++]; }

    var constants = { pi: Math.PI, e: Math.E, tau: Math.PI * 2 };
    var funcs = {
        sqrt: Math.sqrt,
        abs: Math.abs,
        round: Math.round,
        floor: Math.floor,
        ceil: Math.ceil,
        sin: Math.sin,
        cos: Math.cos,
        tan: Math.tan,
        log: function(x) { return Math.log10 ? Math.log10(x) : Math.log(x) / Math.LN10; },
        ln: Math.log,
        min: function() { return Math.min.apply(null, arguments); },
        max: function() { return Math.max.apply(null, arguments); }
    };

    function parseAddSub() {
        var left = parseMulDiv();
        while (peek() && peek().type === "op" && (peek().value === "+" || peek().value === "-")) {
            var op = consume().value;
            var right = parseMulDiv();
            left = (op === "+") ? (left + right) : (left - right);
        }
        return left;
    }

    function parseMulDiv() {
        var left = parsePower();
        while (peek() && peek().type === "op" && (peek().value === "*" || peek().value === "/" || peek().value === "%")) {
            var op = consume().value;
            var right = parsePower();
            if (op === "*") left = left * right;
            else if (op === "/") left = left / right;
            else left = left % right;
        }
        return left;
    }

    function parsePower() {
        var base = parseUnary();
        if (peek() && peek().type === "op" && peek().value === "^") {
            consume();
            var exp = parsePower();
            return Math.pow(base, exp);
        }
        return base;
    }

    function parseUnary() {
        if (peek() && peek().type === "op" && (peek().value === "+" || peek().value === "-")) {
            var op = consume().value;
            var val = parseUnary();
            return op === "-" ? -val : val;
        }
        return parsePrimary();
    }

    function parsePrimary() {
        var tok = peek();
        if (!tok) throw new Error("Expression incomplète");
        if (tok.type === "num") {
            consume();
            return tok.value;
        }
        if (tok.type === "lparen") {
            consume();
            var inner = parseAddSub();
            if (!peek() || peek().type !== "rparen") throw new Error("Parenthèse manquante");
            consume();
            return inner;
        }
        if (tok.type === "ident") {
            consume();
            var name = tok.value;
            if (peek() && peek().type === "lparen") {
                var fn = funcs[name];
                if (!fn) throw new Error("Fonction inconnue");
                consume();
                var args = [];
                if (!peek() || peek().type !== "rparen") {
                    args.push(parseAddSub());
                    while (peek() && peek().type === "sep") {
                        consume();
                        args.push(parseAddSub());
                    }
                }
                if (!peek() || peek().type !== "rparen") throw new Error("Parenthèse manquante");
                consume();
                if (args.length === 0) throw new Error("Argument manquant");
                return fn.apply(null, args);
            }
            if (Object.prototype.hasOwnProperty.call(constants, name)) {
                return constants[name];
            }
            throw new Error("Identifiant inconnu");
        }
        throw new Error("Jeton inattendu");
    }

    try {
        var result = parseAddSub();
        if (pos !== tokens.length) return { ok: false, error: "Syntaxe invalide" };
        if (typeof result !== "number" || !isFinite(result) || isNaN(result)) {
            return { ok: false, error: "Résultat indéfini" };
        }
        var cleaned = Math.abs(result) < 1e-12 ? 0 : Number(result.toPrecision(12));
        return { ok: true, value: cleaned, formatted: String(cleaned) };
    } catch (e) {
        return { ok: false, error: e.message || "Erreur" };
    }
}

/**
 * Filtre et trie les fenêtres Hyprland ouvertes pour le mode saut rapide `@`.
 * @param {Array} toplevels
 * @param {string} query
 * @returns {Array<{toplevel: *, address: string, title: string, appClass: string, workspace: string, activated: boolean}>}
 */
function filterWindows(toplevels, query) {
    if (!toplevels) return [];
    var q = (query || "").toLowerCase().trim();
    var items = [];

    for (var i = 0; i < toplevels.length; i++) {
        var top = toplevels[i];
        if (!top) continue;
        var ipc = top.lastIpcObject || {};
        var appClass = ipc.class || ipc.initialClass || (top.wayland && top.wayland.appId) || "";
        var title = top.title || (top.wayland && top.wayland.title) || ipc.title || appClass || "";
        if (!title && !appClass) continue;

        var ws = "";
        if (top.workspace && top.workspace.name) ws = String(top.workspace.name);
        else if (top.workspace && top.workspace.id !== undefined) ws = String(top.workspace.id);
        else if (ipc.workspace) ws = String(ipc.workspace.name || ipc.workspace.id || "");

        var addr = top.address ? String(top.address) : "";
        if (addr && addr.indexOf("0x") !== 0) addr = "0x" + addr;

        var haystack = (title + " " + appClass + " " + ws).toLowerCase();
        if (q && haystack.indexOf(q) === -1) continue;

        items.push({
            toplevel: top,
            address: addr,
            title: title,
            appClass: appClass,
            workspace: ws,
            activated: !!top.activated
        });
    }

    items.sort(function(a, b) {
        if (q) {
            var aStarts = a.title.toLowerCase().indexOf(q) === 0 || a.appClass.toLowerCase().indexOf(q) === 0;
            var bStarts = b.title.toLowerCase().indexOf(q) === 0 || b.appClass.toLowerCase().indexOf(q) === 0;
            if (aStarts !== bStarts) return aStarts ? -1 : 1;
        }
        if (a.activated !== b.activated) return a.activated ? 1 : -1;
        return a.title.localeCompare(b.title);
    });
    return items;
}

/**
 * Analyse la sortie brute de `cliphist list` en entrées structurées.
 * @param {string} rawText
 * @param {number} maxEntries
 * @returns {Array<{raw: string, id: string, preview: string, isImage: boolean}>}
 */
function parseClipboardEntries(rawText, maxEntries) {
    if (!rawText) return [];
    var cap = (typeof maxEntries === "number" && maxEntries > 0) ? Math.floor(maxEntries) : 200;
    var lines = String(rawText).split("\n");
    var entries = [];
    for (var i = 0; i < lines.length && entries.length < cap; i++) {
        var line = lines[i];
        var tab = line.indexOf("\t");
        if (tab <= 0) continue;
        var id = line.slice(0, tab);
        var preview = line.slice(tab + 1).replace(/\s+/g, " ").trim();
        entries.push({
            raw: line,
            id: id,
            preview: preview,
            isImage: preview.indexOf("[[ binary data") === 0
        });
    }
    return entries;
}

/**
 * Filtre les entrées du presse-papiers par sous-chaîne insensible à la casse.
 * @param {Array} entries
 * @param {string} query
 * @param {number} limit
 * @returns {Array}
 */
function filterClipboardEntries(entries, query, limit) {
    if (!entries) return [];
    var cap = (typeof limit === "number" && limit > 0) ? Math.floor(limit) : 40;
    var q = (query || "").toLowerCase().trim();
    if (!q) return entries.slice(0, cap);

    var filtered = [];
    for (var i = 0; i < entries.length && filtered.length < cap; i++) {
        var entry = entries[i];
        if (!entry) continue;
        if ((entry.preview || "").toLowerCase().indexOf(q) !== -1) {
            filtered.push(entry);
        }
    }
    return filtered;
}
