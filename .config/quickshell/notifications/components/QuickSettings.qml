import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import ".."
import "../../theme"
import "../../components"
import "../../caffeine"
import "../../services"

ColumnLayout {
    id: root

    spacing: Theme.spacingSm

    // États matériels réactifs natifs (zéro fork shell) :
    // - Networking.wifiEnabled pilote le commutateur logiciel rfkill.
    // - Bluetooth.defaultAdapter.enabled pilote l'adaptateur via D-Bus (org.bluez, servi par hdg-bluetooth ou BlueZ).
    // Un clic droit ouvre le gestionnaire correspondant.
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: !!(btAdapter && btAdapter.enabled)

    function openManager(program) {
        Quickshell.execDetached(["uwsm", "app", "--", program, "ui"]);
        NotificationService.panelVisible = false;
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingSm

        PopupIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: root.wifiEnabled ? "󰖩" : "󰖪"
            description: "Wi-Fi · clic droit : hdg-nm"
            selected: root.wifiEnabled
            onClicked: {
                Networking.wifiEnabled = !Networking.wifiEnabled;
            }
            onRightClicked: root.openManager("hdg-nm")
        }

        PopupIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: root.btEnabled ? "󰂯" : "󰂲"
            description: "Bluetooth · clic droit : hdg-bluetooth"
            selected: root.btEnabled
            enabled: root.btAdapter !== null
            onClicked: {
                if (root.btAdapter) {
                    root.btAdapter.enabled = !root.btAdapter.enabled;
                }
            }
            onRightClicked: root.openManager("hdg-bluetooth")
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
