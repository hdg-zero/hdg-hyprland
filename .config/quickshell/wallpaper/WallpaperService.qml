pragma ComponentBehavior: Bound
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Fond d'écran et apparence du shell.
//  - Liste des fonds de ~/.config/hypr/picture, chacun avec son accent (fixé à la main).
//  - Changement à chaud via l'IPC de hyprpaper :
//      hyprctl hyprpaper wallpaper '[mon], [path], [fit_mode]'   (wiki Hypr, hyprpaper)
//  - Choix mémorisés entre deux sessions dans $XDG_STATE_HOME/quickshell/by-shell/<id>/appearance.json
//    (FileView + JsonAdapter, doc Quickshell.Io v0.3).
// Ce singleton n'importe pas Theme : c'est Theme qui lit ses propriétés.
Singleton {
    id: root

    readonly property string pictureDir: Quickshell.env("HOME") + "/.config/hypr/picture"
    readonly property string noirPath: Quickshell.shellPath("wallpaper/assets/noir-pur.png")

    // Fonds vectoriels/géométriques et Noir pur (8 entrées = grille 2×4).
    readonly property var wallpapers: [
        { name: "Ardoise", path: pictureDir + "/vn-ardoise.jpg", accent: "#9fb6c6" },
        { name: "Isométrie", path: pictureDir + "/vn-isometrie.jpg", accent: "#7fd2ff" },
        { name: "Ondes", path: pictureDir + "/vn-ondes.jpg", accent: "#7fdcc6" },
        { name: "Prisme", path: pictureDir + "/vn-prisme.jpg", accent: "#8fb8ff" },
        { name: "Orbite", path: pictureDir + "/vn-orbite.jpg", accent: "#8fc4ff" },
        { name: "Éclipse", path: pictureDir + "/vn-eclipse.jpg", accent: "#f5c58c" },
        { name: "Aube", path: pictureDir + "/vn-aube.jpg", accent: "#f3c97a" },
        { name: "Noir pur", path: noirPath, accent: "#8297a6" }
    ]

    // Fond appliqué par hyprpaper.conf au démarrage (avant que le shell ne réapplique le choix).
    readonly property string defaultPath: pictureDir + "/vn-ardoise.jpg"

    readonly property string currentPath: (root.settings.wallpaper !== "" && indexOf(root.settings.wallpaper) >= 0) ? root.settings.wallpaper : defaultPath
    readonly property int currentIndex: indexOf(currentPath)
    readonly property string currentAccent: currentIndex >= 0 ? wallpapers[currentIndex].accent : ""
    readonly property bool matchAccent: root.settings.matchAccent
    readonly property bool matte: root.settings.matte

    function indexOf(path) {
        for (let i = 0; i < wallpapers.length; i++) {
            if (wallpapers[i].path === path) return i;
        }
        return -1;
    }

    function setWallpaper(path) {
        if (!path) return;
        root.settings.wallpaper = path;
        apply(path, 0);
    }

    function setMatchAccent(value) { root.settings.matchAccent = value; }

    function setMatte(value) {
        root.settings.matte = value;
        syncBlur();
    }

    // Noir mat : coupe le flou côté Hyprland pour économiser le GPU (config Lua 0.56+).
    function syncBlur() {
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ decoration = { blur = { enabled = " + (root.settings.matte ? "false" : "true") + " } } })"]);
    }

    // Un hyprctl reload recharge hyprland.lua (qui réactive le flou) : on recoupe
    // immédiatement le flou si le thème Noir mat est actif.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event && event.name === "configreloaded" && root.settings.matte) {
                root.syncBlur();
            }
        }
    }

    // Un appel par écran, plus le fond de secours (écrans branchés plus tard).
    function apply(path, attempt) {
        if (applyProcess.running) {
            pendingPath = path;
            return;
        }
        var args = [", " + path + ", cover"];
        var screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++) {
            if (screens[i] && screens[i].name) args.push(screens[i].name + ", " + path + ", cover");
        }
        applyAttempt = attempt || 0;
        applyProcess.command = ["sh", "-c",
            // hyprctl renvoie 0 même quand hyprpaper ne répond pas : on lit aussi sa sortie.
            "status=0; for a in \"$@\"; do out=$(hyprctl hyprpaper wallpaper \"$a\" 2>&1) || status=1; "
            + "case \"$out\" in *rror*|*ouldn*|*not*) status=1;; esac; done; exit $status",
            "sh"].concat(args);
        applyProcess.running = true;
    }

    property string pendingPath: ""
    property int applyAttempt: 0

    Process {
        id: applyProcess
        onExited: function(exitCode) {
            if (root.pendingPath !== "") {
                const next = root.pendingPath;
                root.pendingPath = "";
                root.apply(next, 0);
            } else if (exitCode !== 0 && root.applyAttempt < 5) {
                // hyprpaper peut démarrer après le shell : nouvel essai, 2 s plus tard.
                retryTimer.restart();
            }
        }
    }

    Timer {
        id: retryTimer
        interval: 2000
        onTriggered: root.apply(root.currentPath, root.applyAttempt + 1)
    }

    FileView {
        id: stateFile
        path: Quickshell.statePath("appearance.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.restore()
        onLoadFailed: function(error) {
            // Premier lancement : le fichier n'existe pas encore, on écrit les valeurs par défaut.
            if (error === FileViewError.FileNotFound) writeAdapter();
        }
        adapter: root.settings
    }

    readonly property JsonAdapter settings: JsonAdapter {
        property string wallpaper: ""
        property bool matchAccent: true
        property bool matte: false
    }

    property bool restored: false
    function restore() {
        if (restored) return;
        restored = true;
        if (root.settings.wallpaper !== "" && indexOf(root.settings.wallpaper) < 0) {
            root.settings.wallpaper = defaultPath;
            apply(defaultPath, 0);
        } else if (root.settings.wallpaper !== "" && root.settings.wallpaper !== defaultPath) {
            apply(root.settings.wallpaper, 0);
        }
        if (root.settings.matte) syncBlur();
    }
}
