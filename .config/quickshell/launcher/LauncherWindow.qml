pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../components"
import "../services"
import "./components"

PanelWindow {
    id: root

    required property var targetScreen
    screen: targetScreen

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: LauncherService.launcherVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-launcher"

    // Maintient la fenêtre active pendant l'animation de fermeture
    visible: LauncherService.launcherVisible || animProgress > 0.01

    // Progression d'animation d'ouverture/fermeture style Apple.
    // Lazy loading : la fenêtre n'existe désormais que quand le service demande l'ouverture
    // (ou pendant les 300 ms de keepalive post-fermeture). Pour que le ressort d'ouverture
    // (Easing.OutBack) se voie à chaque création, la progression démarre à 0 et le binding
    // n'est établi qu'une fois le fenêtre montée (Component.onCompleted) — sinon
    // animProgress s'initialiserait directement à 1 et l'animation d'entrée serait perdue.
    property real animProgress: 0.0
    Component.onCompleted: {
        animProgress = Qt.binding(function() {
            return LauncherService.launcherVisible ? 1.0 : 0.0;
        });
    }
    Behavior on animProgress {
        NumberAnimation {
            duration: LauncherService.launcherVisible ? 220 : 160
            easing.type: LauncherService.launcherVisible ? Easing.OutBack : Easing.InQuad
            easing.overshoot: 1.12
        }
    }

    readonly property string searchQuery: searchBar.text
    property int selectedIndex: 0
    property int selectedIndexCmd: -1

    readonly property string trimmedQuery: root.searchQuery.trim()
    readonly property string modePrefix: trimmedQuery.length > 0 ? trimmedQuery.charAt(0) : ""
    readonly property string mode: {
        if (modePrefix === ">") return "command";
        if (modePrefix === "=") return "calc";
        if (modePrefix === "@") return "window";
        if (modePrefix === ":") return "clipboard";
        return "app";
    }
    readonly property bool isCommandMode: mode === "command"
    readonly property string modeQuery: mode === "app" ? trimmedQuery : trimmedQuery.substring(1).trim()
    readonly property string commandString: isCommandMode ? modeQuery : ""

    // Calcul dynamique du Top 5 des commandes les plus fréquentes (filtrables par la saisie)
    readonly property var topCommands: LauncherService.topCommandsFor(root.commandString)

    // Liste filtrée et triée par fréquence d'utilisation (MRU) et pertinence.
    readonly property var filteredApps: LauncherService.filterApps(root.mode === "app" ? root.searchQuery : "")
    readonly property var calcResult: root.mode === "calc"
        ? LauncherService.evaluateExpression(root.modeQuery)
        : ({ ok: false, error: "" })
    readonly property var filteredWindows: root.mode === "window"
        ? LauncherService.filterWindows(Hyprland.toplevels ? Hyprland.toplevels.values : [], root.modeQuery)
        : []
    readonly property var filteredClipboard: root.mode === "clipboard"
        ? ClipboardService.filter(root.modeQuery)
        : []

    onModeChanged: {
        root.selectedIndex = 0;
        root.selectedIndexCmd = -1;
        if (mode === "clipboard") {
            ClipboardService.refresh();
        }
    }

    property bool isLaunching: false

    function launchSelected() {
        if (root.isLaunching) return;

        if (root.mode === "command") {
            root.isLaunching = true;
            if (root.selectedIndexCmd >= 0 && root.selectedIndexCmd < root.topCommands.length) {
                LauncherService.launchCommand(root.topCommands[root.selectedIndexCmd].command);
            } else {
                LauncherService.launchCommand(root.commandString);
            }
            return;
        }
        if (root.mode === "calc") {
            if (root.calcResult && root.calcResult.ok) {
                root.isLaunching = true;
                LauncherService.copyText(root.calcResult.formatted);
            }
            return;
        }
        if (root.mode === "window") {
            if (filteredWindows.length > 0 && selectedIndex >= 0 && selectedIndex < filteredWindows.length) {
                root.isLaunching = true;
                LauncherService.focusWindow(filteredWindows[selectedIndex]);
            }
            return;
        }
        if (root.mode === "clipboard") {
            if (filteredClipboard.length > 0 && selectedIndex >= 0 && selectedIndex < filteredClipboard.length) {
                root.isLaunching = true;
                LauncherService.copyClipboardEntry(filteredClipboard[selectedIndex].raw);
            }
            return;
        }
        if (filteredApps.length > 0 && selectedIndex >= 0 && selectedIndex < filteredApps.length) {
            root.isLaunching = true;
            LauncherService.launchApp(filteredApps[selectedIndex]);
        }
    }

    // Fonctions unifiées de navigation clavier (grille, listes et commandes shell)
    function navigateHorizontal(delta) {
        if (root.mode !== "app" || filteredApps.length === 0) return;
        root.selectedIndex = (root.selectedIndex + delta + filteredApps.length) % filteredApps.length;
    }

    function navigateVertical(delta) {
        if (root.mode === "command") {
            const maxCmd = root.topCommands.length - 1;
            root.selectedIndexCmd = Math.max(-1, Math.min(maxCmd, root.selectedIndexCmd + delta));
        } else if (root.mode === "window") {
            if (filteredWindows.length === 0) return;
            root.selectedIndex = (root.selectedIndex + delta + filteredWindows.length) % filteredWindows.length;
        } else if (root.mode === "clipboard") {
            if (filteredClipboard.length === 0) return;
            root.selectedIndex = (root.selectedIndex + delta + filteredClipboard.length) % filteredClipboard.length;
        } else if (root.mode === "app" && filteredApps.length > 0) {
            root.selectedIndex = Math.max(0, Math.min(filteredApps.length - 1, root.selectedIndex + (delta * 5)));
        }
    }

    onVisibleChanged: {
        if (visible && LauncherService.launcherVisible) {
            root.isLaunching = false;
            searchBar.reset();
        } else if (!visible) {
            root.isLaunching = false;
        }
    }

    // Fond assombri avec fondu fluide
    Rectangle {
        id: backdrop
        anchors.fill: parent
        // Voile léger : sous le seuil ignore_alpha du flou, seul le lanceur est flouté.
        color: Theme.scrim
        opacity: root.animProgress

        MouseArea {
            anchors.fill: parent
            onClicked: LauncherService.close()
        }
    }

    // Plaque de verre Verre noir (33 % de la largeur d'écran, radius-xl)
    Rectangle {
        id: dialogCard
        anchors.centerIn: parent
        width: Math.max(480, Math.round(Theme.relWidth(0.33, root.screen)))
        implicitHeight: dialogLayout.implicitHeight + Theme.spacingLg * 2
        radius: Theme.radiusXLarge
        color: Theme.glass
        clip: true

        // Lumière interne et contour spéculaire, au-dessus du contenu (z).
        Rectangle {
            z: 10
            visible: !Theme.matte
            x: dialogCard.radius; y: 1
            width: Math.max(0, dialogCard.width - dialogCard.radius * 2); height: 1
            color: Theme.sheen
        }
        GlassRim { z: 10; anchors.fill: parent; radius: dialogCard.radius }

        // Animation d'ouverture et fermeture style Apple (Spotlight / Springboard)
        scale: 0.92 + (0.08 * root.animProgress)
        opacity: Math.min(1.0, root.animProgress * 1.25)
        transformOrigin: Item.Center

        // Événements clavier globaux
        Keys.onEscapePressed: function(event) {
            LauncherService.close();
            event.accepted = true;
        }
        Keys.onLeftPressed: function(event) {
            if (root.mode === "app") {
                root.navigateHorizontal(-1);
                event.accepted = true;
            }
        }
        Keys.onRightPressed: function(event) {
            if (root.mode === "app") {
                root.navigateHorizontal(1);
                event.accepted = true;
            }
        }
        Keys.onTabPressed: function(event) {
            if (root.mode === "app") root.navigateHorizontal(1);
            else root.navigateVertical(1);
            event.accepted = true;
        }
        Keys.onBacktabPressed: function(event) {
            if (root.mode === "app") root.navigateHorizontal(-1);
            else root.navigateVertical(-1);
            event.accepted = true;
        }

        ColumnLayout {
            id: dialogLayout
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Theme.spacingLg
            }
            spacing: Theme.spacingLg

            LauncherSearchBar {
                id: searchBar
                mode: root.mode
                onTextChanged: {
                    root.isLaunching = false;
                    root.selectedIndex = 0;
                    root.selectedIndexCmd = -1;
                }
                onAccepted: root.launchSelected()
                onMoved: function(delta) { root.navigateVertical(delta); }
            }

            LauncherCommandCard {
                visible: root.mode === "command"
                command: root.commandString
                history: root.topCommands
                selectedIndex: root.selectedIndexCmd
                onLaunch: function(command) { LauncherService.launchCommand(command); }
            }

            LauncherCalcCard {
                visible: root.mode === "calc"
                expression: root.modeQuery
                result: root.calcResult
            }

            LauncherWindowList {
                visible: root.mode === "window"
                windows: root.filteredWindows
                selectedIndex: root.selectedIndex
                targetScreen: root.screen
                onSelectWindow: function(idx) { root.selectedIndex = idx; }
                onActivateWindow: function(winEntry) {
                    root.isLaunching = true;
                    LauncherService.focusWindow(winEntry);
                }
            }

            LauncherClipboardList {
                visible: root.mode === "clipboard"
                entries: root.filteredClipboard
                selectedIndex: root.selectedIndex
                loading: ClipboardService.loading
                targetScreen: root.screen
                onSelectEntry: function(idx) { root.selectedIndex = idx; }
                onCopyEntry: function(entry) {
                    root.isLaunching = true;
                    LauncherService.copyClipboardEntry(entry.raw);
                }
                onDeleteEntry: function(entry) {
                    ClipboardService.remove(entry.raw);
                    if (root.selectedIndex >= root.filteredClipboard.length && root.filteredClipboard.length > 0) {
                        root.selectedIndex = root.filteredClipboard.length - 1;
                    }
                }
            }

            LauncherAppGrid {
                visible: root.mode === "app"
                targetScreen: root.screen
                apps: root.filteredApps
                selectedIndex: root.selectedIndex
                onLaunch: function(index) { LauncherService.launchApp(root.filteredApps[index]); }
            }
        }
    }
}
