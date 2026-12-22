pragma ComponentBehavior: Bound
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Fond d'écran et apparence du shell.
//  - Liste des fonds de ~/.config/hypr/picture, chacun avec son accent (fixé à la main).
//  - Affichage par swaybg, lancé par ~/.config/hypr/scripts/wallpaper.sh.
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

    readonly property string defaultPath: pictureDir + "/vn-ardoise.jpg"

    readonly property string currentPath: indexOf(root.settings.wallpaper) >= 0 ? root.settings.wallpaper : defaultPath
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
        apply();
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

    // Affiche currentPath ; un choix fait pendant un changement en cours est appliqué ensuite.
    function apply(): void {
        if (applyProcess.running) {
            applyPending = true;
            return;
        }
        applyProcess.command = [Quickshell.env("HOME") + "/.config/hypr/scripts/wallpaper.sh", root.currentPath];
        applyProcess.running = true;
    }

    property bool applyPending: false

    Process {
        id: applyProcess
        onExited: {
            if (!root.applyPending) return;
            root.applyPending = false;
            root.apply();
        }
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
            if (error !== FileViewError.FileNotFound) return;
            writeAdapter();
            root.restore();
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
        // Fond retiré de la liste depuis : retour au fond par défaut.
        if (indexOf(root.settings.wallpaper) < 0) root.settings.wallpaper = "";
        apply();
        if (root.settings.matte) syncBlur();
    }
}
