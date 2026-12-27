const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInNewContext } = require('node:vm');
const { test } = require('node:test');
const assert = require('node:assert/strict');

const resolver = {};
runInNewContext(
    readFileSync(join(__dirname, '../.config/quickshell/components/IconResolver.js'), 'utf8')
        .replace(/^\.pragma library\s*/, ''),
    resolver
);

test('expandIconCandidates gère reverse-DNS, extensions et clés auto-référentielles sans boucle', () => {
    const nautilusCandidates = resolver.expandIconCandidates({
        id: 'org.gnome.Nautilus',
        name: 'Files Browser',
        icon: 'nautilus.svg',
        execString: '/usr/bin/nautilus --new-window',
    });
    assert.ok(nautilusCandidates.includes('nautilus.svg'));
    assert.ok(nautilusCandidates.includes('nautilus'));
    assert.ok(nautilusCandidates.includes('gnome-nautilus'));
    assert.ok(nautilusCandidates.includes('files-browser'));

    // Clés auto-référentielles (vscodium -> vscodium, distrobox -> distrobox)
    const selfRef = resolver.expandIconCandidates({
        id: 'vscodium',
        name: 'VSCodium',
        icon: 'vscodium',
        execString: 'distrobox',
    });
    assert.equal(selfRef.filter(c => c === 'vscodium').length, 1);
    assert.equal(selfRef.filter(c => c === 'distrobox').length, 1);
});

test('resolveAppIcon gère chemins directs, alias, repli -symbolic et absence d\'icône', () => {
    assert.equal(resolver.resolveAppIcon(null), '');
    assert.equal(
        resolver.resolveAppIcon({ icon: '/usr/share/pixmaps/custom.png' }),
        'file:///usr/share/pixmaps/custom.png'
    );
    assert.equal(
        resolver.resolveAppIcon({ icon: 'file:///tmp/icon.svg' }),
        'file:///tmp/icon.svg'
    );

    const resolvedAlias = resolver.resolveAppIcon(
        { name: 'Code', icon: 'code.png' },
        name => (name === 'visual-studio-code' ? '/icons/vscode.svg' : '')
    );
    assert.equal(resolvedAlias, '/icons/vscode.svg');

    const resolvedSymbolic = resolver.resolveAppIcon(
        { name: 'Outil', icon: 'preferences-system' },
        name => (name === 'preferences-system-symbolic' ? '/icons/pref-sym.svg' : '')
    );
    assert.equal(resolvedSymbolic, '/icons/pref-sym.svg');

    assert.equal(resolver.resolveAppIcon({ name: 'Inconnu', icon: 'missing' }, () => ''), '');
});

test('getFallbackIcon associe les icônes Nerd Font attendues par catégorie', () => {
    assert.equal(resolver.getFallbackIcon(null), '󰘔');
    assert.equal(resolver.getFallbackIcon({ name: 'Mullvad Browser' }), '󰈹');
    assert.equal(resolver.getFallbackIcon({ name: 'Kitty', comment: 'Terminal' }), '󰞷');
    assert.equal(resolver.getFallbackIcon({ name: 'VSCodium' }), '󰨞');
    assert.equal(resolver.getFallbackIcon({ id: 'org.gnome.Nautilus' }), '󰉋');
    assert.equal(resolver.getFallbackIcon({ name: 'Bitwarden', comment: 'Password manager' }), '󰌋');
    assert.equal(resolver.getFallbackIcon({ name: 'Application quelconque' }), '󰘔');
});

test('resolveWindowIcon priorise desktopEntry.icon puis gère reverse-DNS et alias de fenêtres', () => {
    assert.equal(
        resolver.resolveWindowIcon(
            'kitty',
            { icon: 'kitty-custom' },
            name => (name === 'kitty-custom' ? '/icons/kitty-custom.svg' : '')
        ),
        '/icons/kitty-custom.svg'
    );

    assert.equal(
        resolver.resolveWindowIcon(
            'org.gnome.Nautilus',
            null,
            name => (name === 'nautilus' ? '/icons/nautilus.svg' : '')
        ),
        '/icons/nautilus.svg'
    );

    assert.equal(
        resolver.resolveWindowIcon(
            'Bitwarden',
            null,
            name => (name === 'bitwarden' ? '/icons/bitwarden.svg' : '')
        ),
        '/icons/bitwarden.svg'
    );

    assert.equal(
        resolver.resolveWindowIcon(
            'vscodium-wayland',
            null,
            name => (name === 'vscodium' ? '/icons/vscodium.svg' : '')
        ),
        '/icons/vscodium.svg'
    );

    assert.equal(
        resolver.resolveWindowIcon(
            'Mullvad Browser',
            null,
            name => (name === 'mullvad-browser' ? '/icons/mullvad.svg' : '')
        ),
        '/icons/mullvad.svg'
    );

    // Le gestionnaire et le sélecteur de hdg-files partagent une icône. Sans alias, le suffixe
    // « portal » du sélecteur donnerait celle des réglages système.
    const icons = ['io.github.hdg_zero.Files', 'applications-system-symbolic'];
    for (const cls of ['io.github.hdg_zero.Files', 'io.github.hdg_zero.Files.Portal']) {
        assert.equal(
            resolver.resolveWindowIcon(cls, null, name => (icons.includes(name) ? name : '')),
            'io.github.hdg_zero.Files'
        );
    }

    assert.equal(resolver.resolveWindowIcon('', null, () => ''), '');
});

test("les fenêtres de l'agent prennent l'icône d'agent-ws, ou un glyphe de terminal sans lui", () => {
    const entry = { id: 'agent-ws', name: 'Agent IA', icon: 'agent-ws' };
    const withIcon = name => (name === 'agent-ws' ? '/icons/agent-ws.svg' : '');
    for (const cls of ['agent-ws', 'agent-ia']) {
        assert.equal(resolver.resolveWindowIcon(cls, null, withIcon), '/icons/agent-ws.svg');
        assert.equal(resolver.resolveWindowIcon(cls, null, () => ''), '');
        assert.equal(resolver.getWindowFallbackIcon(cls), '󰆍');
    }
    assert.equal(resolver.resolveAppIcon(entry, withIcon), '/icons/agent-ws.svg');
    assert.equal(resolver.resolveAppIcon(entry, () => ''), '');
});

test('getWindowFallbackIcon associe les glyphes attendus pour la barre des tâches', () => {
    assert.equal(resolver.getWindowFallbackIcon(''), '󰣆');
    assert.equal(resolver.getWindowFallbackIcon('kitty'), '󰆍');
    assert.equal(resolver.getWindowFallbackIcon('firefox'), '󰖟');
    assert.equal(resolver.getWindowFallbackIcon('VSCodium'), '󰨞');
    assert.equal(resolver.getWindowFallbackIcon('org.gnome.Nautilus'), '󰉋');
    assert.equal(resolver.getWindowFallbackIcon('Spotify'), '󰓇');
    assert.equal(resolver.getWindowFallbackIcon('vesktop'), '󰙯');
    assert.equal(resolver.getWindowFallbackIcon('Mullvad VPN'), '󰒄');
    assert.equal(resolver.getWindowFallbackIcon('Slack'), '󰒱');
    assert.equal(resolver.getWindowFallbackIcon('unknown-app'), '󰣆');
});
