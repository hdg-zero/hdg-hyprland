.pragma library

var DEFAULT_ALIAS_MAP = {
    "navigateur mullvad": "mullvad-browser",
    "mullvad": "mullvad-browser",
    "mullvadbrowser": "mullvad-browser",
    "vscodium": "vscodium",
    "codium": "vscodium",
    "code": "visual-studio-code",
    "cursor": "co.anysphere.cursor",
    "agent-ia": "agent-ws",
    "agent-ws": "agent-ws",
    "distrobox": "distrobox",
    "portal": "applications-system-symbolic",
    "xdg-desktop-portal-gtk": "applications-system-symbolic",
    "io.github.hdg_zero.Files.Portal": "io.github.hdg_zero.Files",
    "user-dirs-update-gtk": "user-home",
    "user folders update": "user-home",
    "lstopo": "hwloc",
    "hardware locality lstopo": "hwloc",
    "avahi zeroconf browser": "network-wired",
    "avahi ssh server browser": "network-wired",
    "avahi vnc server browser": "network-wired",
    "view file": "document-open",
    "access prompt": "security-medium",
    "manage printing": "cups",
    "bitwarden": "bitwarden",
    "nautilus": "org.gnome.Nautilus"
};

function expandIconCandidates(app, aliasMap) {
    if (!app) return [];
    var map = aliasMap || DEFAULT_ALIAS_MAP;
    var iconName = app.icon || "";
    var appId = app.id || app.name || "";
    var appName = (app.name || "").toLowerCase();
    var execStr = (app.execString || app.command || "").toString().toLowerCase();

    var candidates = [];
    if (iconName) {
        candidates.push(iconName);
        candidates.push(iconName.toLowerCase());
        candidates.push(iconName.replace(/\.(png|svg|xpm|ico)$/i, ""));
    }
    if (appId) {
        candidates.push(appId);
        candidates.push(appId.toLowerCase());
        var dotParts = appId.toLowerCase().split(".");
        if (dotParts.length > 1) {
            candidates.push(dotParts[dotParts.length - 1]);
            if (dotParts[1] === "gnome") candidates.push("gnome-" + dotParts[dotParts.length - 1]);
        }
    }
    if (appName) {
        candidates.push(appName);
        candidates.push(appName.replace(/\s+/g, "-"));
    }
    if (execStr) {
        var execBinary = execStr.split(/\s+/)[0].split("/").pop();
        if (execBinary) candidates.push(execBinary);
    }

    // Expansion des alias en UNE passe bornée (déduplication sur clé auto-référentielle).
    var seen = Object.create(null);
    var expanded = [];
    for (var i = 0; i < candidates.length; i++) {
        var c = candidates[i];
        if (!c || seen[c]) continue;
        seen[c] = true;
        expanded.push(c);
        var mapped = Object.prototype.hasOwnProperty.call(map, c) ? map[c] : undefined;
        if (mapped && !seen[mapped]) {
            seen[mapped] = true;
            expanded.push(mapped);
        }
    }
    return expanded;
}

function resolveAppIcon(app, iconPathResolver, aliasMap) {
    if (!app) return "";
    var iconName = app.icon || "";

    if (iconName.indexOf("/") === 0) return "file://" + iconName;
    if (iconName.indexOf("file://") === 0) return iconName;

    var candidates = expandIconCandidates(app, aliasMap);
    for (var k = 0; k < candidates.length; k++) {
        var term = candidates[k];
        if (!term) continue;
        if (term.indexOf("/") === 0) return "file://" + term;
        if (term.indexOf("file://") === 0) return term;

        if (typeof iconPathResolver === "function") {
            var clean = term.replace(/\.(png|svg|xpm|ico)$/i, "");
            var resolved = iconPathResolver(clean);
            if (resolved) return resolved;

            resolved = iconPathResolver(clean.toLowerCase());
            if (resolved) return resolved;

            if (clean.indexOf("-symbolic") === -1) {
                resolved = iconPathResolver(clean + "-symbolic");
                if (resolved) return resolved;
            }
        }
    }
    return "";
}

function getFallbackIcon(app) {
    if (!app) return "󰘔";
    var str = ((app.name || "") + " " + (app.comment || "") + " " + (app.id || "") + " " + (app.execString || "")).toLowerCase();
    if (str.indexOf("browser") !== -1 || str.indexOf("web") !== -1 || str.indexOf("mullvad") !== -1 || str.indexOf("chrome") !== -1 || str.indexOf("navig") !== -1) return "󰈹";
    if (str.indexOf("terminal") !== -1 || str.indexOf("kitty") !== -1 || str.indexOf("foot") !== -1 || str.indexOf("sh") !== -1 || str.indexOf("console") !== -1) return "󰞷";
    if (str.indexOf("code") !== -1 || str.indexOf("edit") !== -1 || str.indexOf("dev") !== -1 || str.indexOf("cursor") !== -1 || str.indexOf("codium") !== -1) return "󰨞";
    if (str.indexOf("file") !== -1 || str.indexOf("folder") !== -1 || str.indexOf("dossier") !== -1 || str.indexOf("nautilus") !== -1) return "󰉋";
    if (str.indexOf("network") !== -1 || str.indexOf("wifi") !== -1 || str.indexOf("server") !== -1 || str.indexOf("ssh") !== -1 || str.indexOf("vnc") !== -1) return "󰛳";
    if (str.indexOf("security") !== -1 || str.indexOf("key") !== -1 || str.indexOf("pass") !== -1 || str.indexOf("pinentry") !== -1 || str.indexOf("prompt") !== -1) return "󰌋";
    if (str.indexOf("hard") !== -1 || str.indexOf("cpu") !== -1 || str.indexOf("topo") !== -1 || str.indexOf("monit") !== -1 || str.indexOf("hwloc") !== -1) return "󰍛";
    if (str.indexOf("video") !== -1 || str.indexOf("media") !== -1 || str.indexOf("audio") !== -1 || str.indexOf("camera") !== -1) return "󰕼";
    if (str.indexOf("setting") !== -1 || str.indexOf("config") !== -1 || str.indexOf("portal") !== -1 || str.indexOf("pref") !== -1) return "󰒓";
    if (str.indexOf("print") !== -1 || str.indexOf("cup") !== -1) return "󰐪";
    return "󰘔";
}

function resolveWindowIcon(appClass, desktopEntry, iconPathResolver, aliasMap) {
    if (desktopEntry && desktopEntry.icon && typeof iconPathResolver === "function") {
        var entryIcon = iconPathResolver(desktopEntry.icon);
        if (entryIcon) return entryIcon;
    }

    if (appClass && appClass.trim().length > 0) {
        var c = appClass.trim();
        var resolved = resolveAppIcon(
            { id: c, name: c, icon: desktopEntry ? (desktopEntry.icon || "") : "" },
            iconPathResolver,
            aliasMap
        );
        if (resolved) return resolved;

        if (typeof iconPathResolver === "function") {
            var lower = c.toLowerCase();
            if (lower.indexOf("codium") !== -1 || lower.indexOf("vsc") !== -1) {
                var pCodium = iconPathResolver("vscodium") || iconPathResolver("codium") || iconPathResolver("code");
                if (pCodium) return pCodium;
            }
            if (lower.indexOf("nautilus") !== -1) {
                var pNautilus = iconPathResolver("org.gnome.Nautilus") || iconPathResolver("nautilus") || iconPathResolver("system-file-manager");
                if (pNautilus) return pNautilus;
            }
            if (lower.indexOf("mullvad") !== -1 && lower.indexOf("browser") !== -1) {
                var pMullvad = iconPathResolver("mullvad-browser");
                if (pMullvad) return pMullvad;
            }
            if (lower.indexOf("bitwarden") !== -1) {
                var pBitwarden = iconPathResolver("bitwarden");
                if (pBitwarden) return pBitwarden;
            }
        }
    }
    return "";
}

function getWindowFallbackIcon(appClass) {
    if (!appClass) return "󰣆";
    var cls = appClass.toLowerCase();
    if (cls.indexOf("kitty") !== -1 || cls.indexOf("terminal") !== -1 || cls === "agent-ws" || cls === "agent-ia") return "󰆍";
    if (cls.indexOf("zen") !== -1 || cls.indexOf("firefox") !== -1 || cls.indexOf("chrome") !== -1 || cls.indexOf("browser") !== -1) return "󰖟";
    if (cls.indexOf("code") !== -1 || cls.indexOf("codium") !== -1 || cls.indexOf("cursor") !== -1 || cls.indexOf("vsc") !== -1) return "󰨞";
    if (cls.indexOf("nautilus") !== -1 || cls.indexOf("thunar") !== -1 || cls.indexOf("file") !== -1) return "󰉋";
    if (cls.indexOf("spotify") !== -1 || cls.indexOf("feishin") !== -1) return "󰓇";
    if (cls.indexOf("discord") !== -1 || cls.indexOf("vesktop") !== -1) return "󰙯";
    if (cls.indexOf("mullvad") !== -1 || cls.indexOf("vpn") !== -1) return "󰒄";
    if (cls.indexOf("slack") !== -1) return "󰒱";
    return "󰣆";
}
