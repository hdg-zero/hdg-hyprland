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

    // Fonds connus. Un fichier ajouté plus tard au dossier n'apparaît qu'une fois listé ici :
    // l'accent est un choix de design, pas une extraction automatique.
    // group « photos » : tes images ; group « verre-noir » : les fonds de la maquette
    // (exportés en 3840 × 2160, préfixe vn-, dans le même dossier picture/).
    readonly property string designDir: pictureDir
    readonly property var wallpapers: [
        { group: "photos", name: "Nuit", path: pictureDir + "/wd_4.jpg", accent: "#8fc9c9" },
        { group: "photos", name: "Lac", path: pictureDir + "/wd_blue.jpg", accent: "#7fc8e0" },
        { group: "photos", name: "Iceberg", path: pictureDir + "/w2.jpg", accent: "#a9c4ff" },
        { group: "photos", name: "Lune", path: pictureDir + "/wd_3.jpg", accent: "#d6d0c4" },
        { group: "photos", name: "Dune", path: pictureDir + "/wd_2.jpg", accent: "#b8c0c8" },
        { group: "photos", name: "Désert", path: pictureDir + "/wd_red.jpg", accent: "#e8a08c" },
        { group: "photos", name: "Volcan", path: pictureDir + "/wd_red2.jpg", accent: "#f29a6e" },
        { group: "photos", name: "Graphite", path: pictureDir + "/w1.jpg", accent: "#a9b3bc" },
        { group: "verre-noir", name: "Ardoise", path: designDir + "/vn-ardoise.jpg", accent: "#9fb6c6" },
        { group: "verre-noir", name: "Nébuleuse", path: designDir + "/vn-nebuleuse.jpg", accent: "#c2a8ff" },
        { group: "verre-noir", name: "Orbite", path: designDir + "/vn-orbite.jpg", accent: "#8fc4ff" },
        { group: "verre-noir", name: "Éclipse", path: designDir + "/vn-eclipse.jpg", accent: "#f5c58c" },
        { group: "verre-noir", name: "Prisme", path: designDir + "/vn-prisme.jpg", accent: "#8fb8ff" },
        { group: "verre-noir", name: "Isométrie", path: designDir + "/vn-isometrie.jpg", accent: "#7fd2ff" },
        { group: "verre-noir", name: "Ondes", path: designDir + "/vn-ondes.jpg", accent: "#7fdcc6" },
        { group: "verre-noir", name: "Aube", path: designDir + "/vn-aube.jpg", accent: "#f3c97a" },
        { group: "verre-noir", name: "Noir pur", path: noirPath, accent: "#8297a6" }
    ]

    function wallpapersIn(group) {
        return wallpapers.filter(function(w) { return w.group === group; });
    }

    // Fond appliqué par hyprpaper.conf au démarrage (avant que le shell ne réapplique le choix).
    readonly property string defaultPath: pictureDir + "/wd_4.jpg"

    readonly property string currentPath: settings.wallpaper !== "" ? settings.wallpaper : defaultPath
    readonly property int currentIndex: indexOf(currentPath)
    readonly property string currentAccent: currentIndex >= 0 ? wallpapers[currentIndex].accent : ""
    readonly property bool matchAccent: settings.matchAccent
    readonly property bool matte: settings.matte

    function indexOf(path) {
        for (var i = 0; i < wallpapers.length; i++) {
            if (wallpapers[i].path === path) return i;
        }
        return -1;
    }

    function setWallpaper(path) {
        if (!path) return;
        settings.wallpaper = path;
        apply(path, 0);
    }

    function setMatchAccent(value) { settings.matchAccent = value; }

    function setMatte(value) {
        settings.matte = value;
        syncBlur();
    }

    // Noir mat : coupe le flou côté Hyprland pour économiser le GPU (config Lua 0.56+).
    function syncBlur() {
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ decoration = { blur = { enabled = " + (settings.matte ? "false" : "true") + " } } })"]);
    }

    // Un hyprctl reload recharge hyprland.lua (qui réactive le flou) : on recoupe
    // immédiatement le flou si le thème Noir mat est actif.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event && event.name === "configreloaded" && settings.matte) {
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
        for (var i = 0; i < screens.length; i++) {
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
                var next = root.pendingPath;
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

        JsonAdapter {
            id: settings
            property string wallpaper: ""
            property bool matchAccent: true
            property bool matte: false
        }
    }

    property bool restored: false
    function restore() {
        if (restored) return;
        restored = true;
        if (settings.wallpaper !== "" && settings.wallpaper !== defaultPath) apply(settings.wallpaper, 0);
        if (settings.matte) syncBlur();
    }
}
