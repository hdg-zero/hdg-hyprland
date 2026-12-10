pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../components/IconResolver.js" as IconResolver
import "LauncherLogic.js" as LauncherLogic

Singleton {
    id: root

    property bool launcherVisible: false
    property var appHistory: ({})
    property var cmdHistory: ({})
    property var iconCache: ({})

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
            var parsed = JSON.parse(json);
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
            var parsed = JSON.parse(json);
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
            var updated = Object.assign({}, root.appHistory);
            updated[appId] = (updated[appId] || 0) + 1;
            root.appHistory = updated;
            saveHistory();
        }

        root.close();

        if (app.command && app.command.length > 0) {
            Quickshell.execDetached(["uwsm", "app", "--"].concat(app.command));
        } else if (app.execString) {
            var argv = LauncherLogic.parseExecString(app.execString);
            if (argv.length > 0) {
                Quickshell.execDetached(["uwsm", "app", "--"].concat(argv));
            } else if (typeof app.execute === "function") {
                app.execute();
            }
        } else if (typeof app.execute === "function") {
            app.execute();
        }
    }

    function launchCommand(cmd) {
        root.close();
        var targetCmd = (cmd !== undefined && cmd !== null) ? cmd.toString().trim() : "";

        if (targetCmd.length > 0) {
            Quickshell.execDetached(["uwsm", "app", "--", "kitty", "sh", "-c", targetCmd + "; exec ${SHELL:-bash}"]);
        } else {
            Quickshell.execDetached(["uwsm", "app", "--", "kitty"]);
        }

        if (targetCmd.length > 0) {
            root.cmdHistory = LauncherLogic.recordCommand(root.cmdHistory, targetCmd, Date.now(), 100);
            saveCmdHistory();
        }
    }

    function toggle() {
        launcherVisible = !launcherVisible;
    }

    function open() {
        launcherVisible = true;
    }

    function close() {
        launcherVisible = false;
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
