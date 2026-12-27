pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../theme"
import "../../components"
import "../../components/IconResolver.js" as IconResolver
import "../popups"

Item {
    id: root

    property var parentWindow: null

    property real maximumWidth: Infinity
    implicitWidth: visible ? Math.min(maximumWidth, taskRow.implicitWidth) : 0
    implicitHeight: Theme.pillHeight

    function revealFocused() {
        for (let i = 0; i < taskRow.children.length; i++) {
            const item = taskRow.children[i];
            if (!item.isFocused)
                continue;
            if (item.x < taskScroll.contentX)
                taskScroll.contentX = item.x;
            else if (item.x + item.width > taskScroll.contentX + taskScroll.width)
                taskScroll.contentX = Math.max(0, item.x + item.width - taskScroll.width);
            break;
        }
    }
    onWidthChanged: Qt.callLater(revealFocused)
    visible: Hyprland.toplevels.values.length > 0

    Flickable {
        id: taskScroll
        anchors.fill: parent
        contentWidth: taskRow.implicitWidth
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        RowLayout {
            id: taskRow
            width: implicitWidth
            height: taskScroll.height
            spacing: Theme.taskSpacing
            Repeater {
                // Modèle natif : une fenêtre ouverte ou fermée ne recrée pas les autres icônes.
                model: Hyprland.toplevels

                delegate: Rectangle {
                    id: taskItem
                    required property var modelData

                    readonly property var toplevel: modelData
                    readonly property bool isFocused: toplevel ? toplevel.activated : false
                    onIsFocusedChanged: {
                        if (isFocused)
                            Qt.callLater(root.revealFocused);
                    }
                    readonly property bool isHovered: taskMouse.containsMouse

                    signal entered
                    signal exited

                    readonly property string appClass: {
                        if (!toplevel)
                            return "";
                        if (toplevel.lastIpcObject && toplevel.lastIpcObject.class) {
                            return toplevel.lastIpcObject.class;
                        }
                        if (toplevel.lastIpcObject && toplevel.lastIpcObject.initialClass) {
                            return toplevel.lastIpcObject.initialClass;
                        }
                        if (toplevel.wayland && toplevel.wayland.appId) {
                            return toplevel.wayland.appId;
                        }
                        return "";
                    }

                    readonly property var desktopEntry: {
                        // Dépendance explicite : la recherche est refaite quand la liste des
                        // applications est chargée ou change.
                        const loaded = DesktopEntries.applications.values.length > 0;
                        return loaded && appClass ? DesktopEntries.heuristicLookup(appClass) : null;
                    }

                    readonly property string iconSource: IconResolver.resolveWindowIcon(
                        appClass,
                        desktopEntry,
                        function(name) { return Quickshell.iconPath(name, true); }
                    )

                    // Ignorer les applications invisibles ou sans classe
                    visible: appClass !== ""

                    implicitWidth: 26
                    implicitHeight: Theme.pillHeight
                    radius: Theme.radiusPill

                    // Fenêtre focalisée : module actif (`active`), survol : `hover`.
                    color: isFocused ? Theme.active : (taskMouse.containsMouse ? Theme.hover : "transparent")
                    border.color: "transparent"
                    border.width: 0

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.animDurationFast
                            easing.type: Theme.easingType
                        }
                    }
                    Behavior on border.color {
                        ColorAnimation {
                            duration: Theme.animDurationFast
                            easing.type: Theme.easingType
                        }
                    }

                    // Popup paresseuse par tâche : instanciée au premier survol prolongé de l'icône,
                    // puis conservée jusqu'à la fermeture de la fenêtre.
                    LazyPopup {
                        id: appLazy
                        targetWindow: root.parentWindow
                        anchor: taskItem
                        keepAlive: true
                        popupComponent: Component {
                            AppPopup {
                                toplevel: taskItem.toplevel
                                appClass: taskItem.appClass
                                iconSource: taskItem.iconSource
                            }
                        }
                    }

                    // Rendu natif et thread-safe d'icônes Quickshell IconImage
                    IconImage {
                        id: appIcon
                        anchors.centerIn: parent
                        width: 20
                        height: 20
                        asynchronous: true
                        source: taskItem.iconSource
                        visible: taskItem.iconSource !== "" && status === Image.Ready
                    }

                    // Fallback texte si l'icône n'est pas trouvable
                    Text {
                        anchors.centerIn: parent
                        visible: !appIcon.visible
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSizeHeader
                        color: taskItem.isFocused ? Theme.accent : Theme.textPrimary
                        textFormat: Text.PlainText
                        text: IconResolver.getWindowFallbackIcon(taskItem.appClass)
                    }

                    MouseArea {
                        id: taskMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

                        onEntered: {
                            taskItem.entered();
                        }

                        onExited: {
                            taskItem.exited();
                        }

                        onClicked: function (mouse) {
                            if (!taskItem.toplevel)
                                return;

                            var addr = taskItem.toplevel.address || "";
                            if (addr && addr.indexOf("0x") !== 0) {
                                addr = "0x" + addr;
                            }

                            if (mouse.button === Qt.LeftButton) {
                                if (addr) {
                                    // Focus atomique (bascule de workspace + focus fenêtre) via socket IPC Lua.
                                    Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + addr + "\" })");
                                } else if (taskItem.toplevel.wayland && typeof taskItem.toplevel.wayland.activate === "function") {
                                    taskItem.toplevel.wayland.activate();
                                }
                            } else if (mouse.button === Qt.MiddleButton) {
                                if (taskItem.toplevel.wayland && typeof taskItem.toplevel.wayland.close === "function") {
                                    taskItem.toplevel.wayland.close();
                                } else if (addr) {
                                    Hyprland.dispatch("hl.dsp.window.close({ window = \"address:" + addr + "\" })");
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    // La molette fait défiler toutes les fenêtres sans ajouter de ligne à la barre.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: function (wheel) {
            var delta = wheel.angleDelta.x || wheel.angleDelta.y || wheel.pixelDelta.x || wheel.pixelDelta.y;
            taskScroll.contentX = Math.max(0, Math.min(taskScroll.contentWidth - taskScroll.width, taskScroll.contentX - delta));
            wheel.accepted = true;
        }
    }
}
