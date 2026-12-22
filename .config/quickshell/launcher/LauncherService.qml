pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../session"
import "../components/IconResolver.js" as IconResolver
import "LauncherLogic.js" as LauncherLogic

Singleton {
    id: root

    property bool launcherVisible: false
    property string screenName: ""
    readonly property string terminal: "kitty"
    property var appHistory: ({})
    property var cmdHistory: ({})
    property var iconCache: ({})
    property var clipboardEntries: []
    property bool clipboardLoading: false

    readonly property var applicationIndex: {
        if (!DesktopEntries.applications) return [];
        var list = DesktopEntries.applications.values || DesktopEntries.applications;
        return LauncherLogic.buildApplicationIndex(list);
    }

    onApplicationIndexChanged: root.iconCache = ({})

    Process {
        id: ensureStateDir
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\"", "--", Quickshell.statePath("launcher_history.json")]
        Component.onCompleted: running = true
    }

    Process {
        id: clipListProc
        command: ["cliphist", "list"]
        stdout: StdioCollector { id: clipOut }
        onExited: function(exitCode) {
            root.clipboardLoading = false;
            if (exitCode === 0) {
                root.clipboardEntries = LauncherLogic.parseClipboardEntries(clipOut.text, 200);
            } else {
                root.clipboardEntries = [];
            }
        }
    }

    FileView {
        id: historyFile
        path: Quickshell.statePath("launcher_history.json")
        preload: true
        blockLoading: false
        printErrors: false

        onLoaded: root.loadHistoryFromView()
        onFileChanged: root.loadHistoryFromView()
    }

    FileView {
        id: cmdHistoryFile
        path: Quickshell.statePath("cmd_history.json")
        preload: true
        blockLoading: false
        printErrors: false

        onLoaded: root.loadCmdHistoryFromView()
        onFileChanged: root.loadCmdHistoryFromView()
    }

    function loadHistoryFromView() {
        var json = historyFile.text();
        if (!json) return;
        try {
            let parsed = JSON.parse(json);
            if (parsed && typeof parsed === "object") {
                root.appHistory = parsed;
            }
        } catch (e) {
            root.appHistory = {};
        }
    }

    function saveHistory() {
        historyFile.setText(JSON.stringify(root.appHistory));
    }

    function loadCmdHistoryFromView() {
        var json = cmdHistoryFile.text();
        if (!json) return;
        try {
            const parsed = JSON.parse(json);
            if (parsed && typeof parsed === "object") {
                root.cmdHistory = parsed;
            }
        } catch (e) {
            root.cmdHistory = {};
        }
    }

    function saveCmdHistory() {
        cmdHistoryFile.setText(JSON.stringify(root.cmdHistory));
    }

    function resolveAppIcon(app) {
        if (!app) return "";
        var appId = app.id || app.name || "";
        if (appId && root.iconCache[appId] !== undefined) {
            return root.iconCache[appId];
        }

        var resolved = IconResolver.resolveAppIcon(app, function(name) {
            return Quickshell.iconPath(name, true);
        });
        if (appId) root.iconCache[appId] = resolved;
        return resolved;
    }

    function getFallbackIcon(app) {
        return IconResolver.getFallbackIcon(app);
    }

    function filterApps(searchQuery) {
        return LauncherLogic.filterAndSortApps(root.applicationIndex, searchQuery, root.appHistory);
    }

    function topCommandsFor(commandString) {
        return LauncherLogic.computeTopCommands(root.cmdHistory, commandString, 5);
    }

    function launchApp(app) {
        if (!app) return;

        var appId = app.id || app.name || "";
        if (appId) {
            const updated = Object.assign({}, root.appHistory);
            updated[appId] = (updated[appId] || 0) + 1;
            root.appHistory = updated;
            saveHistory();
        }

        root.close();

        var command = LauncherLogic.buildLaunchCommand(app, root.terminal);
        if (command.length > 0) {
            Quickshell.execDetached({ command: command, workingDirectory: app.workingDirectory || "" });
        }
    }

    function launchCommand(cmd) {
        root.close();
        var targetCmd = (cmd !== undefined && cmd !== null) ? cmd.toString().trim() : "";

        if (targetCmd.length > 0) {
            Quickshell.execDetached(["uwsm", "app", "--", root.terminal, "sh", "-c", targetCmd + "; exec ${SHELL:-bash}"]);
        } else {
            Quickshell.execDetached(["uwsm", "app", "--", root.terminal]);
        }

        if (targetCmd.length > 0) {
            root.cmdHistory = LauncherLogic.recordCommand(root.cmdHistory, targetCmd, Date.now(), 100);
            saveCmdHistory();
        }
    }

    function toggle() {
        if (launcherVisible) close();
        else open();
    }

    function open() {
        screenName = ScreenService.focusedName();
        launcherVisible = true;
    }

    function close() {
        launcherVisible = false;
        clearClipboardCache();
    }

    function evaluateExpression(expr) {
        return LauncherLogic.evaluateExpression(expr);
    }

    function filterWindows(toplevels, query) {
        return LauncherLogic.filterWindows(toplevels, query);
    }

    function focusWindow(winEntry) {
        if (!winEntry) return;
        root.close();
        if (winEntry.address) {
            Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + winEntry.address + "\" })");
        } else if (winEntry.toplevel && winEntry.toplevel.wayland && typeof winEntry.toplevel.wayland.activate === "function") {
            winEntry.toplevel.wayland.activate();
        }
    }

    function refreshClipboard() {
        if (clipListProc.running) return;
        root.clipboardLoading = true;
        clipListProc.running = true;
    }

    function clearClipboardCache() {
        root.clipboardEntries = [];
        root.clipboardLoading = false;
    }

    function filterClipboard(query) {
        return LauncherLogic.filterClipboardEntries(root.clipboardEntries, query, 40);
    }

    function copyClipboardEntry(rawLine) {
        if (!rawLine) return;
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "--", rawLine]);
        root.close();
    }

    function deleteClipboardEntry(rawLine) {
        if (!rawLine) return;
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist delete", "--", rawLine]);
        root.clipboardEntries = root.clipboardEntries.filter(function(entry) {
            return entry.raw !== rawLine;
        });
    }

    function copyText(text) {
        if (text === undefined || text === null || String(text) === "") return;
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "--", String(text)]);
        root.close();
    }

    // Raccourci clavier, lié dans binds.lua : Hyprland prévient le shell sans lancer de processus.
    GlobalShortcut {
        name: "launcher"
        description: "Ouvrir le lanceur"
        onPressed: root.toggle()
    }

    // Gestionnaire IPC dédié pour le lanceur.
    // NOTE (doc Quickshell Io/IpcHandler v0.3.x) : "Argument and return types must be
    // explicitly specified or they will not be registered." Sans « : void », les fonctions
    // ne sont pas enregistrées et `qs ipc call launcher toggle` échoue silencieusement.
    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }
    }
}
