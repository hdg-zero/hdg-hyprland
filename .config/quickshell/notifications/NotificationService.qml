pragma ComponentBehavior: Bound
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications as Notifs
import "../session"

Singleton {
    id: root

    property bool dnd: root.settings.dnd
    property bool panelVisible: false
    property string panelScreenName: ""
    property string toastScreenName: ""
    property var activeToasts: []
    property var receivedAt: ({})

    FileView {
        id: notifStateFile
        path: Quickshell.statePath("notifications.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) writeAdapter();
        }
        adapter: root.settings
    }

    readonly property JsonAdapter settings: JsonAdapter {
        property bool dnd: false
    }

    // Validation stricte du contenu textuel d'une notification :
    // Élimine les notifications vides, les balises HTML orphelines (<p></p>, <span>),
    // les entités HTML (&nbsp;) et les espaces/séparateurs invisibles Unicode.
    // Doc officielle Quickshell v0.3.1 (https://quickshell.org/docs/v0.3.1/types/Quickshell.Services.Notifications/Notification/) :
    // summary et body sont des chaînes exposées par le serveur D-Bus.
    function isValidNotification(notif): bool {
        if (!notif) return false;
        var stripText = function(str) {
            if (!str) return "";
            return str
                .replace(/<[^>]*>/g, "")
                .replace(/&[a-zA-Z0-9#]+;/g, " ")
                .replace(/[\s\u200B\u00A0\uFEFF]+/g, " ")
                .trim();
        };
        var sum = stripText(notif.summary);
        var body = stripText(notif.body);
        return sum.length > 0 || body.length > 0;
    }

    // Le contenu est validé une fois, à la réception : tout ce qui est suivi est affichable.
    readonly property var history: notifServer.trackedNotifications.values
    readonly property int unreadCount: history.length
    // Au-delà, les plus anciennes sont retirées de l'historique.
    readonly property int maxHistory: 100

    Notifs.NotificationServer {
        id: notifServer

        bodySupported: true
        bodyMarkupSupported: false
        // Désactivé par défaut : sans ces annonces, les applications n'envoient pas leurs boutons.
        actionsSupported: true
        persistenceSupported: true
        imageSupported: true
        // Conserve l'historique quand le shell se recharge.
        keepOnReload: true

        onNotification: function(notif) {
            if (!notif) return;

            // Rejet immédiat de toute notification dépourvue de contenu textuel signifiant
            if (!root.isValidNotification(notif)) {
                if (typeof notif.dismiss === "function") {
                    notif.dismiss();
                }
                notif.tracked = false;
                return;
            }

            notif.tracked = true;

            // L'horodatage reste disponible dans l'historique, y compris en DND. L'heure d'arrivée
            // d'une notification reprise après un rechargement du shell est inconnue.
            var receivedId = notif.id;
            if (!notif.lastGeneration) {
                const times = Object.assign({}, root.receivedAt);
                times[receivedId] = Date.now();
                root.receivedAt = times;
            }

            notif.closed.connect(function() {
                var remainingTimes = Object.assign({}, root.receivedAt);
                delete remainingTimes[receivedId];
                root.receivedAt = remainingTimes;
                root.dismissToast(receivedId);
            });

            Qt.callLater(root.trimHistory);

            // Reprise après un rechargement du shell : historique seul, sans toast.
            if (notif.lastGeneration) return;

            // En mode Ne Pas Déranger, seules les alertes critiques (ex: batterie 10 %) affichent un toast.
            var isCritical = notif.urgency === Notifs.NotificationUrgency.Critical;
            if (root.dnd && !isCritical) return;

            var timeoutMs = 6000;
            // Urgence
            if (notif.urgency === Notifs.NotificationUrgency.Low) {
                timeoutMs = 3500;
            } else if (isCritical) {
                timeoutMs = 0; // Infini pour les alertes critiques
            }

            root.addToast(notif, timeoutMs);
        }
    }

    // Différé : la notification reçue n'entre dans l'historique qu'après onNotification.
    function trimHistory() {
        root.history.slice(0, Math.max(0, root.history.length - root.maxHistory))
            .forEach(function(oldest) { oldest.expire(); });
    }

    Component { id: lifetimeFactory; ToastLifetime {} }

    // Une seule minuterie pour toutes les jauges : la fenêtre des toasts est redessinée cinq fois
    // par seconde au plus, quel que soit leur nombre.
    Timer {
        interval: 200
        repeat: true
        running: root.activeToasts.some(function(toast) { return toast.lifetime.counting; })
        onTriggered: root.activeToasts.forEach(function(toast) {
            if (toast.lifetime.counting) toast.lifetime.updateRemaining();
        })
    }

    function releaseToast(toast) {
        if (!toast.lifetime) return;
        toast.lifetime.stop();
        toast.lifetime.destroy();
    }

    function addToast(notif, timeoutMs) {
        root.dismissToast(notif.id);
        var lifetime = lifetimeFactory.createObject(root, {durationMs: timeoutMs});
        var toast = {id: notif.id, notification: notif, timeout: timeoutMs,
            createdAt: Date.now(), lifetime: lifetime};
        lifetime.expired.connect(function() {
            if (root.activeToasts.some(function(t) { return t.lifetime === lifetime; }))
                root.dismissToast(toast.id);
        });
        if (root.activeToasts.length === 0) root.toastScreenName = ScreenService.focusedName();
        var list = root.activeToasts.slice();
        list.unshift(toast);
        while (list.length > 4) root.releaseToast(list.pop());
        root.activeToasts = list;
    }

    function togglePanel() {
        if (!root.panelVisible) root.panelScreenName = ScreenService.focusedName();
        root.panelVisible = !root.panelVisible;
    }

    function toggleDnd() {
        root.settings.dnd = !root.settings.dnd;
    }

    function clearAll() {
        root.history.slice().forEach(function(notif) { notif.dismiss(); });
        root.activeToasts.forEach(root.releaseToast);
        root.activeToasts = [];
    }

    function dismissNotification(notif) {
        if (!notif) return;
        var id = notif.id;
        if (notif && typeof notif.dismiss === "function") {
            notif.dismiss();
        }
        root.dismissToast(id);
    }

    function dismissToast(toastId) {
        if (!root.activeToasts.some(function(t) { return t.id === toastId; })) return;
        var list = root.activeToasts.filter(function(t) {
            var keep = t.id !== toastId && (!t.notification || t.notification.id !== toastId);
            if (!keep) root.releaseToast(t);
            return keep;
        });
        root.activeToasts = list;
    }

    // Raccourci clavier, lié dans binds.lua : Hyprland prévient le shell sans lancer de processus.
    GlobalShortcut {
        name: "notifications"
        description: "Ouvrir le centre de contrôle"
        onPressed: root.togglePanel()
    }

    // Gestionnaire IPC pour contrôle externe (CLI ou scripts) : quickshell ipc call notifications toggle
    IpcHandler {
        target: "notifications"

        function toggle(): void {
            root.togglePanel();
        }

        function toggleDnd(): void {
            root.toggleDnd();
        }

        function clear(): void {
            root.clearAll();
        }
    }

    // ==========================================
    // PERSISTANCE DU BLOC-NOTES (Scratchpad)
    // ==========================================
    // Maintenu dans le singleton pour survivre à la destruction/recréation du Loader
    // dans shell.qml et garantir une écriture atomique sur disque même lors d'une fermeture rapide.
    property string scratchpadText: ""
    property bool scratchpadLoaded: false
    property bool scratchpadDirty: false

    Process {
        id: ensureStateDir
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\"", "--", Quickshell.statePath("scratchpad.txt")]
        Component.onCompleted: running = true
    }

    FileView {
        id: scratchpadFile
        path: Quickshell.statePath("scratchpad.txt")
        preload: true
        blockLoading: false
        printErrors: false

        onLoaded: root.loadNotesFromDisk()
        onFileChanged: root.loadNotesFromDisk()
        onLoadFailed: root.scratchpadLoaded = true
    }

    Timer {
        id: saveNotesTimer
        interval: 300
        repeat: false
        onTriggered: {
            if (!root.scratchpadLoaded) return;
            scratchpadFile.setText(root.scratchpadText);
            root.scratchpadDirty = false;
        }
    }

    function loadNotesFromDisk() {
        root.scratchpadLoaded = true;
        var content = scratchpadFile.text();
        if (!root.scratchpadDirty && content !== undefined && content !== null) {
            root.scratchpadText = content;
        }
    }

    function updateNotes(text) {
        if (!root.scratchpadLoaded) return;
        root.scratchpadDirty = true;
        root.scratchpadText = text;
        saveNotesTimer.restart();
    }

    function flushNotes(text) {
        if (!root.scratchpadLoaded) {
            return;
        }
        if (text !== undefined && text !== null && text !== root.scratchpadText) {
            root.scratchpadText = text;
            root.scratchpadDirty = true;
        }
        saveNotesTimer.stop();
        if (root.scratchpadDirty) {
            scratchpadFile.setText(root.scratchpadText);
            root.scratchpadDirty = false;
        }
    }

    onPanelVisibleChanged: {
        if (!panelVisible) {
            root.flushNotes();
        }
    }
}
