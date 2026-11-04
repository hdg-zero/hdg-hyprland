import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../theme"
import "../../components"
import ".."

Rectangle {
    id: root

    // Groupe capsule discret ; le bureau actif est une lentille (SelectionLens).
    implicitHeight: BarStyle.pillHeight
    implicitWidth: wsRow.implicitWidth + 6
    radius: height / 2
    color: Theme.fillSubtle
    border.color: Theme.matte ? Theme.rim : "transparent"
    border.width: Theme.matte ? 1 : 0

    // Changement d'espace de travail résilient : activation d'objet Quickshell native
    // et dispatch Hyprland direct par socket IPC (zéro fork de sous-processus).
    // Doc officielle Quickshell v0.3.1 (https://quickshell.org/docs/v0.3.1/types/Quickshell.Hyprland/Hyprland/#dispatch) :
    // Hyprland.dispatch() communique directement via le socket IPC sans fork de processus externe.
    function changeWorkspace(target) {
        var str = target.toString();
        if (typeof target === "number") {
            var ws = Hyprland.workspaces ? Hyprland.workspaces.values.find(function(w) { return w.id === target; }) : null;
            if (ws && typeof ws.activate === "function") {
                ws.activate();
            }
        }
        // Hyprland 0.56 (config Lua) : `dispatch` attend une expression Lua, plus l'ancienne syntaxe.
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + (typeof target === "number" ? str : JSON.stringify(str)) + " })");
    }

    function handleWheel(wheel) {
        var dy = (wheel && wheel.angleDelta && wheel.angleDelta.y !== 0)
            ? wheel.angleDelta.y
            : ((wheel && wheel.pixelDelta && wheel.pixelDelta.y !== 0) ? wheel.pixelDelta.y : 0);

        if (dy === 0) return;

        // Calcul dynamique de l'espace cible à partir du workspace actuellement actif
        var currentId = (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id) ? Hyprland.focusedWorkspace.id : 1;
        var targetId = dy > 0 ? Math.max(1, currentId - 1) : (currentId + 1);

        changeWorkspace(targetId);

        if (wheel && wheel.accepted !== undefined) {
            wheel.accepted = true;
        }
    }

    // Gestion globale de la molette et du clic sur TOUTE la zone du module Workspaces
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onWheel: function(wheel) {
            root.handleWheel(wheel);
        }
    }

    // Liste dynamique des identifiants d'espaces de travail (1-4 fixes + workspaces actifs supplémentaires)
    property var workspaceIds: {
        var base = [1, 2, 3, 4];
        if (!Hyprland.workspaces) return base;
        
        var values = Hyprland.workspaces.values;
        if (!values) return base;

        for (var i = 0; i < values.length; i++) {
            var id = values[i].id;
            if (id > 0 && base.indexOf(id) === -1) {
                base.push(id);
            }
        }
        base.sort(function(a, b) { return a - b; });
        return base;
    }

    RowLayout {
        id: wsRow
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: root.workspaceIds

            delegate: Item {
                id: wsButton
                required property int modelData

                readonly property int wsId: modelData
                readonly property bool isFocused: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === wsId
                // Doc Quickshell.Hyprland/HyprlandWorkspace v0.3.x : pas de propriété « windows » ;
                // les fenêtres du workspace sont exposées par « toplevels » (ObjectModel → .values).
                readonly property var wsObj: Hyprland.workspaces ? Hyprland.workspaces.values.find(function(w) { return w.id === wsId; }) : null
                readonly property bool hasWindows: !!wsObj && !!wsObj.toplevels && wsObj.toplevels.values.length > 0

                implicitWidth: isFocused ? 26 : 18
                implicitHeight: 16
                Behavior on implicitWidth { NumberAnimation { duration: Theme.animDurationSlow; easing.type: Theme.openEasingType; easing.overshoot: Theme.openOvershoot } }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: !wsButton.isFocused && wsMouse.containsMouse ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animDurationFast; easing.type: Theme.easingType } }
                }

                SelectionLens {
                    anchors.fill: parent
                    shown: wsButton.isFocused
                }

                Text {
                    anchors.centerIn: parent
                    text: wsButton.wsId.toString()
                    font.family: BarStyle.fontFamily
                    font.pixelSize: 11
                    font.weight: wsButton.isFocused ? Font.DemiBold : Font.Medium
                    font.features: { "tnum": 1 }
                    color: wsButton.isFocused ? Theme.textPrimary : (wsButton.hasWindows ? Theme.textSecondary : Theme.textDisabled)

                    Behavior on color {
                        ColorAnimation { duration: Theme.animDurationFast; easing.type: Theme.easingType }
                    }
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: {
                        root.changeWorkspace(wsButton.wsId);
                    }

                    onWheel: function(wheel) {
                        root.handleWheel(wheel);
                    }
                }
            }
        }
    }
}
