import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../theme"
import "../../components"
import "../../services"
import "../../components/Formatters.js" as Formatters

// Popup batterie : niveau, état, autonomie estimée, consommation en watts
// et gouverneur CPU actif (compatible avec auto-cpufreq, sans dépendance power-profiles-daemon).
ModulePopup {
    id: root

    cardWidth: 260
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    property string governor: ""

    readonly property var device: BatteryService.device
    readonly property bool charging: BatteryService.charging
    readonly property string stateLabel: {
        if (!BatteryService.present) return "Indisponible";
        if (BatteryService.full) return "Chargée";
        if (charging) return "En charge";
        return BatteryService.discharging ? "Sur batterie" : "En attente";
    }
    readonly property string remainingStr: BatteryService.present && !BatteryService.full
        ? Formatters.formatDuration(charging ? device.timeToFull : device.timeToEmpty) : ""
    readonly property string wattsStr: BatteryService.present ? Formatters.formatWatts(device.changeRate) : ""
    readonly property color stateAccent: {
        if (charging) return Theme.success;
        if (BatteryService.critical) return Theme.danger;
        return BatteryService.warning ? Theme.warning : Theme.accent;
    }

    FileView {
        id: governorFile
        path: "/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor"
        watchChanges: false
        preload: true
        printErrors: false
        onLoaded: root.governor = (governorFile.text() || "").trim()
        onLoadFailed: root.governor = ""
    }

    onIsOpenChanged: {
        if (isOpen) governorFile.reload();
    }

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                PopupText {
                    text: BatteryService.percentage + " %"
                    font.pixelSize: Theme.fontSizeValue
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.6
                    color: root.stateAccent
                }

                PopupText {
                    text: root.stateLabel
                    font.pixelSize: 12
                    color: Theme.textSecondary
                }
            }

            PopupGlyph {
                text: root.charging ? "󰂄" : "󰁹"
                font.pixelSize: 28
                color: root.stateAccent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.remainingStr !== "" || root.wattsStr !== "" || root.governor !== ""
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                visible: root.remainingStr !== ""
                spacing: Theme.spacingXs

                PopupGlyph { text: "󰥔"; font.pixelSize: 13; color: Theme.textSecondary }
                PopupText {
                    Layout.fillWidth: true
                    text: (root.charging ? "Pleine dans " : "Autonomie : ") + root.remainingStr
                    font.pixelSize: 11
                    color: Theme.textSecondary
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.wattsStr !== ""
                spacing: Theme.spacingXs

                PopupGlyph { text: "󱐋"; font.pixelSize: 13; color: Theme.textSecondary }
                PopupText {
                    Layout.fillWidth: true
                    text: (root.charging ? "Charge : " : "Consommation : ") + root.wattsStr
                    font.pixelSize: 11
                    color: Theme.textSecondary
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.governor !== ""
                spacing: Theme.spacingXs

                PopupGlyph { text: "󰾅"; font.pixelSize: 13; color: Theme.textSecondary }
                PopupText {
                    Layout.fillWidth: true
                    text: "Gouverneur : " + root.governor
                    font.pixelSize: 11
                    color: Theme.textSecondary
                }
            }
        }
    }
}
