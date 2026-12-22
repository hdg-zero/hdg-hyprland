import Quickshell
import Quickshell.Wayland
import QtQuick
import "../theme"
import "../caffeine"

PanelWindow {
    id: root

    required property var targetScreen
    screen: targetScreen

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Math.max(24, Theme.relHeight(Theme.barHeightRatio, root.screen))

    color: "transparent"
    exclusiveZone: implicitHeight
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "qs-bar"

    // Inhibiteur d'inactivité Wayland natif lié au mode caféine
    IdleInhibitor {
        window: root
        enabled: CaffeineService.active
    }

    BarContent {
        parentWindow: root
        implicitHeight: root.implicitHeight
    }
}
