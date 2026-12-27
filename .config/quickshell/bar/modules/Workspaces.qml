pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../theme"
import "../../components"
import "../../components/WheelSteps.js" as WheelSteps

Rectangle {
    id: root

    // Groupe capsule discret ; le bureau actif est une lentille (SelectionLens).
    implicitHeight: Theme.pillHeight
    implicitWidth: wsRow.implicitWidth + 6
    radius: height / 2
    color: Theme.fillSubtle
    border.color: Theme.matte ? Theme.rim : "transparent"
    border.width: Theme.matte ? 1 : 0

    // Changement d'espace de travail via dispatch Hyprland direct par socket IPC (zéro fork).
    function changeWorkspace(id: int): void {
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })");
    }

    readonly property var wheelState: ({ sum: 0, time: 0 })

    function handleWheel(wheel) {
        wheel.accepted = true;
        const steps = WheelSteps.consume(root.wheelState, wheel.angleDelta.y, Date.now());
        if (steps === 0) return;
        const current = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1;
        // Un bureau par événement, même sur un geste ample.
        const target = Math.max(1, current - Math.sign(steps));
        if (target !== current) changeWorkspace(target);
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

        for (let i = 0; i < values.length; i++) {
            const id = values[i].id;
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
            model: ScriptModel { values: root.workspaceIds }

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
                    textFormat: Text.PlainText
                    text: wsButton.wsId.toString()
                    font.family: Theme.fontFamily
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
