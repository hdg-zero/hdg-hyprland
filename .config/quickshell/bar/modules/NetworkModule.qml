import QtQuick
import Quickshell
import "../../theme"
import ".."
import "../components"
import "../../components"
import "../popups"

BarPillButton {
    id: root

    readonly property var activeDevice: SystemMetricsService.activeDevice
    readonly property bool isConnected: SystemMetricsService.isConnected
    readonly property bool isWifi: SystemMetricsService.isWifi
    readonly property bool isWired: SystemMetricsService.isWired
    readonly property var connectedWifiNetwork: SystemMetricsService.connectedWifiNetwork
    readonly property string totalSpeedFormatted: SystemMetricsService.totalSpeedFormatted

    // Popup chargée à la demande par LazyPopup.
    LazyPopup {
        id: netLazy
        targetWindow: root.parentWindow
        anchor: root
        popupComponent: Component {
            NetworkPopup {
                parentWindow: root.parentWindow
                anchorItem: root
            }
        }
    }

    readonly property string netIcon: {
        if (!isConnected) return isWifi ? "󰤮" : "󰌙";
        if (isWifi) {
            var strength = connectedWifiNetwork ? connectedWifiNetwork.signalStrength : 1.0;
            var signal = Math.round(Math.max(0, Math.min(1, strength)) * 100);
            if (signal >= 80) return "󰤨";
            if (signal >= 60) return "󰤥";
            if (signal >= 40) return "󰤢";
            if (signal >= 20) return "󰤟";
            return "󰤯";
        }
        if (isWired) return "󰌘";
        return isWifi ? "󰤮" : "󰌙";
    }

    icon: netIcon
    iconColor: isConnected ? Theme.accent : Theme.textDisabled
    text: isConnected ? totalSpeedFormatted : "Déconnecté"
    customPaddingH: Theme.spacingSm
    customPaddingV: 1
    customWidth: Theme.networkWidth(screenWidth)
    description: "Réseau · " + text + " · clic droit : nmtui"

    onClicked: {
        netLazy.toggle();
    }

    onRightClicked: {
        Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", "nmtui"]);
    }
}
