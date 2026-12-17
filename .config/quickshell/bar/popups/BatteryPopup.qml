import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../../theme"
import "../../components"
import "../../components/Formatters.js" as Formatters

// Popup batterie : niveau, état, autonomie estimée, consommation en watts
// et gouverneur CPU actif (compatible avec auto-cpufreq, sans dépendance power-profiles-daemon).
ModulePopup {
    id: root

    cardWidth: 260
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    property string governor: ""

    readonly property var device: UPower.displayDevice
    readonly property int percentage: {
        if (!device) return 0;
        var p = device.percentage;
        return p <= 1.0 ? Math.round(p * 100) : Math.round(p);
    }
    readonly property bool isCharging: device
        ? (device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.PendingCharge)
        : false
    readonly property bool isFull: device ? (device.state === UPowerDeviceState.FullyCharged) : false
    readonly property string stateLabel: {
        if (!device) return "Indisponible";
        if (isFull) return "Chargée";
        if (isCharging) return "En charge";
        if (device.state === UPowerDeviceState.PendingDischarge) return "En attente";
        return "Sur batterie";
    }
    readonly property string remainingStr: {
        if (!device || isFull) return "";
        return Formatters.formatDuration(isCharging ? device.timeToFull : device.timeToEmpty);
    }
    readonly property string wattsStr: device ? Formatters.formatWatts(device.changeRate) : ""
    readonly property color stateAccent: isCharging
        ? Theme.success
        : (percentage <= 15 ? Theme.danger : (percentage <= 30 ? Theme.warning : Theme.accent))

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
                    text: root.percentage + " %"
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
                text: root.isCharging ? "󰂄" : "󰁹"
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
                    text: (root.isCharging ? "Pleine dans " : "Autonomie : ") + root.remainingStr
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
                    text: (root.isCharging ? "Charge : " : "Consommation : ") + root.wattsStr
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
