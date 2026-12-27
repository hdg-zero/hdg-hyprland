const { readdirSync, readFileSync, statSync } = require('node:fs');
const { join, dirname, relative } = require('node:path');
const { test } = require('node:test');
const assert = require('node:assert/strict');

const qsRoot = join(__dirname, '../.config/quickshell');

function walkFiles(dir) {
    const out = [];
    for (const entry of readdirSync(dir)) {
        const full = join(dir, entry);
        if (statSync(full).isDirectory()) {
            out.push(...walkFiles(full));
        } else {
            out.push(full);
        }
    }
    return out;
}

/**
 * Vérifie l'équilibre des accolades, parenthèses et crochets hors chaînes et commentaires.
 */
function checkBalancedDelimiters(source) {
    const stack = [];
    const pairs = { '{': '}', '(': ')', '[': ']' };
    const closing = { '}': '{', ')': '(', ']': '[' };
    let line = 1;
    let i = 0;

    while (i < source.length) {
        const ch = source[i];
        const next = source[i + 1];

        if (ch === '\n') {
            line++;
            i++;
            continue;
        }
        if (ch === '/' && next === '/') {
            while (i < source.length && source[i] !== '\n') i++;
            continue;
        }
        if (ch === '/' && next === '*') {
            i += 2;
            while (i < source.length && !(source[i] === '*' && source[i + 1] === '/')) {
                if (source[i] === '\n') line++;
                i++;
            }
            i += 2;
            continue;
        }
        if (ch === '"' || ch === "'") {
            const quote = ch;
            i++;
            while (i < source.length) {
                if (source[i] === '\\') {
                    i += 2;
                    continue;
                }
                if (source[i] === '\n') line++;
                if (source[i] === quote) {
                    i++;
                    break;
                }
                i++;
            }
            continue;
        }
        if (pairs[ch]) {
            stack.push({ ch, line });
        } else if (closing[ch]) {
            const top = stack.pop();
            if (!top || top.ch !== closing[ch]) {
                return `délimiteur '${ch}' inattendu ligne ${line}`;
            }
        }
        i++;
    }
    if (stack.length > 0) {
        const last = stack[stack.length - 1];
        return `délimiteur '${last.ch}' non fermé depuis la ligne ${last.line}`;
    }
    return null;
}

const allFiles = walkFiles(qsRoot);
const qmlFiles = allFiles.filter(f => f.endsWith('.qml'));
const qmldirFiles = allFiles.filter(f => f.endsWith('/qmldir') || f.endsWith('\\qmldir'));

test('tous les fichiers QML ont des délimiteurs équilibrés', () => {
    for (const file of qmlFiles) {
        const src = readFileSync(file, 'utf8');
        const err = checkBalancedDelimiters(src);
        assert.equal(err, null, `${relative(qsRoot, file)}: ${err}`);
    }
});

test('toutes les entrées qmldir pointent vers des fichiers existants et réciproquement', () => {
    assert.ok(qmldirFiles.length >= 5);
    for (const qmldir of qmldirFiles) {
        const dir = dirname(qmldir);
        const lines = readFileSync(qmldir, 'utf8').split('\n');
        const declared = new Set();
        for (const raw of lines) {
            const line = raw.trim();
            if (!line || line.startsWith('#')) continue;
            const parts = line.split(/\s+/);
            const targetFile = parts[parts.length - 1];
            declared.add(targetFile);
            assert.doesNotThrow(
                () => statSync(join(dir, targetFile)),
                `${relative(qsRoot, qmldir)} référence un fichier absent : ${targetFile}`
            );
        }
        for (const entry of readdirSync(dir)) {
            if (entry.endsWith('.qml')) {
                assert.ok(
                    declared.has(entry),
                    `${relative(qsRoot, join(dir, entry))} n'est pas déclaré dans ${relative(qsRoot, qmldir)}`
                );
            }
        }
    }
});

test('aucun reliquat des anciens singletons de style ni chemin absolu en dur', () => {
    for (const file of allFiles) {
        if (!file.endsWith('.qml') && !file.endsWith('.js') && !file.endsWith('/qmldir')) continue;
        const src = readFileSync(file, 'utf8');
        assert.equal(
            /\b(BarStyle|PopupStyle|NotificationStyle)\b/.test(src),
            false,
            `Alias historique présent dans ${relative(qsRoot, file)}`
        );
        assert.equal(
            /\/(home|Projets)\//.test(src),
            false,
            `Chemin absolu interdit dans ${relative(qsRoot, file)}`
        );
    }
});

test('aucun module BarPillButton ne masque la propriété parentWindow héritée', () => {
    for (const file of qmlFiles) {
        const src = readFileSync(file, 'utf8');
        if (/^BarPillButton\s*\{/m.test(src)) {
            assert.equal(
                /^\s{4}property\s+var\s+parentWindow\b/m.test(src),
                false,
                `parentWindow masqué dans ${relative(qsRoot, file)}`
            );
        }
    }
});

/** Corps de chaque élément `Text { … }` d'un fichier. */
function textElements(source) {
    const bodies = [];
    for (const match of source.matchAll(/\bText\s*\{/g)) {
        const start = match.index + match[0].length;
        let depth = 1;
        let end = start;
        while (depth > 0 && end < source.length) {
            if (source[end] === '{') depth++;
            if (source[end] === '}') depth--;
            end++;
        }
        bodies.push(source.slice(start, end - 1));
    }
    return bodies;
}

// Par défaut, Text interprète le HTML : un titre de média ou de fenêtre contenant une balise <img>
// ferait partir une requête réseau depuis le shell.
test('tout texte calculé est affiché en PlainText', () => {
    for (const file of qmlFiles) {
        for (const body of textElements(readFileSync(file, 'utf8'))) {
            const binding = body.match(/^\s*text:[ \t]*(.*)$/m);
            if (!binding || /^"[^"]*"$/.test(binding[1].trim())) continue;
            assert.match(
                body, /\btextFormat:\s*Text\.PlainText\b/,
                `${relative(qsRoot, file)} : « text: ${binding[1].trim()} » sans textFormat`
            );
        }
    }
});

test('le lanceur et les raccourcis Hyprland ouvrent le même terminal', () => {
    const qml = readFileSync(join(qsRoot, 'services/Programs.qml'), 'utf8').match(/string terminal: "([^"]+)"/);
    const lua = readFileSync(join(qsRoot, '../hypr/programs.lua'), 'utf8').match(/^\s*terminal = "([^"]+)"/m);
    assert.ok(qml && lua);
    assert.equal(qml[1], lua[1]);
});
