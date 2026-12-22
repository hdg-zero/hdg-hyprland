import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Networking
import "../../theme"
import "../../components"
import "../../caffeine"
import "../../services"

ColumnLayout {
    id: root

    spacing: Theme.spacingSm

    // États matériels réactifs natifs (zéro fork shell) :
    // - Networking.wifiEnabled pilote le commutateur logiciel rfkill.
    // - Bluetooth.defaultAdapter.enabled pilote l'adaptateur BlueZ via D-Bus.
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: !!(btAdapter && btAdapter.enabled)

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingSm

        PopupIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: root.wifiEnabled ? "󰖩" : "󰖪"
            description: "Wi-Fi"
            selected: root.wifiEnabled
            onClicked: {
                Networking.wifiEnabled = !Networking.wifiEnabled;
            }
        }

        PopupIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: root.btEnabled ? "󰂯" : "󰂲"
            description: "Bluetooth"
            selected: root.btEnabled
            enabled: root.btAdapter !== null
            onClicked: {
                if (root.btAdapter) {
                    root.btAdapter.enabled = !root.btAdapter.enabled;
                }
            }
        }

        PopupIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: CaffeineService.active ? "󰅶" : "󰾪"
            description: "Caféine"
            selected: CaffeineService.active
            onClicked: CaffeineService.toggle()
        }

        PopupIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: AudioService.micMuted ? "󰍭" : "󰍬"
            description: AudioService.micMuted ? "Activer le micro" : "Couper le micro"
            selected: !AudioService.micMuted
            destructive: AudioService.micMuted
            onClicked: AudioService.toggleMicMute()
        }

        PopupIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: AudioService.muted ? "󰝟" : "󰕾"
            description: AudioService.muted ? "Activer le son" : "Couper le son"
            selected: !AudioService.muted
            destructive: AudioService.muted
            onClicked: AudioService.toggleMute()
        }
    }
}
