.pragma library

// Le desktop entry identifie l'application même si son nom affiché change.
function applicationKey(notification) {
    if (notification.desktopEntry) return "desktop:" + notification.desktopEntry;
    return "name:" + (notification.appName || "Application");
}

function groupNotifications(notifications, receivedAt) {
    var groups = [];
    var byApplication = Object.create(null);
    var sorted = notifications.slice().sort(function(a, b) {
        return (receivedAt[b.id] || 0) - (receivedAt[a.id] || 0) || b.id - a.id;
    });
    sorted.forEach(function(notification) {
        var key = applicationKey(notification);
        var group = byApplication[key];
        if (!group) {
            group = {
                key: key,
                appName: notification.appName || "Application",
                appIcon: notification.appIcon || "",
                notifications: []
            };
            byApplication[key] = group;
            groups.push(group);
        }
        if (!group.appIcon && notification.appIcon) group.appIcon = notification.appIcon;
        group.notifications.push(notification);
    });
    return groups;
}

function relativeTime(received, now) {
    if (!received) return "";
    var minutes = Math.max(0, Math.floor((now - received) / 60000));
    if (minutes === 0) return "À l'instant";
    if (minutes < 60) return minutes + " min";
    if (minutes < 1440) return Math.floor(minutes / 60) + " h";
    return Math.floor(minutes / 1440) + " j";
}

/**
 * Convertit un texte ou corps HTML léger de notification en texte brut sûr
 * pour un affichage uniforme en `Text.PlainText`.
 * @param {string} str
 * @returns {string}
 */
function plainText(str) {
    if (str === undefined || str === null) return "";
    var text = String(str)
        .replace(/<br\s*\/?>/gi, " ")
        .replace(/<\/p\s*>/gi, " ")
        .replace(/<[^>]*>/g, "")
        .replace(/&nbsp;/gi, " ")
        .replace(/&amp;/gi, "&")
        .replace(/&lt;/gi, "<")
        .replace(/&gt;/gi, ">")
        .replace(/&quot;/gi, '"')
        .replace(/&#39;|&apos;/gi, "'")
        .replace(/&#(\d+);/g, function(_, code) {
            var num = parseInt(code, 10);
            // fromCodePoint : fromCharCode tronque à 16 bits et casse les émojis.
            return num >= 32 && num <= 0x10FFFF ? String.fromCodePoint(num) : " ";
        })
        .replace(/[\u200B\u00A0\uFEFF]+/g, " ")
        .replace(/[ \t\r\n]+/g, " ")
        .trim();
    return text;
}
