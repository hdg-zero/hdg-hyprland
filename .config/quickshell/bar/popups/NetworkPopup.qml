import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../../theme"
import "../../components"

MetricPopup {
    id: root

    property string ipAddress: ""
    property bool subscribed: false

    readonly property var activeDevice: SystemMetricsService.activeDevice
    readonly property bool isConnected: SystemMetricsService.isConnected
    readonly property bool isWifi: SystemMetricsService.isWifi
    readonly property bool isWired: SystemMetricsService.isWired
    readonly property var connectedWifiNetwork: SystemMetricsService.connectedWifiNetwork
    readonly property string ssid: SystemMetricsService.ssid
    readonly property int signal: SystemMetricsService.signal
    readonly property string interfaceName: SystemMetricsService.interfaceName
    readonly property string rxRate: SystemMetricsService.rxRate
    readonly property string txRate: SystemMetricsService.txRate

    contentHeight: Math.max(implicitHeight, contentColumn.implicitHeight + root.contentPadding * 2)

    function syncSubscription() {
        if (root.isOpen && !root.subscribed) {
            root.subscribed = true;
            SystemMetricsService.detailSubscribers += 1;
        } else if (!root.isOpen && root.subscribed) {
            root.subscribed = false;
            SystemMetricsService.detailSubscribers = Math.max(0, SystemMetricsService.detailSubscribers - 1);
        }
    }

    onIsOpenChanged: syncSubscription()
    Component.onDestruction: {
        if (root.subscribed) {
            root.subscribed = false;
            SystemMetricsService.detailSubscribers = Math.max(0, SystemMetricsService.detailSubscribers - 1);
        }
    }

    Process {
        id: getNetDetails
        property string queryInterface: ""
        command: ["sh", "-c", "ip -o addr show dev \"$1\" scope global 2>/dev/null | awk '{split($4,a,\"/\");print a[1];exit}'", "--", getNetDetails.queryInterface]
        stdout: StdioCollector {
            id: netIpOut
        }
        onExited: function(exitCode, exitStatus) {
            var str = netIpOut.text.trim();
            if (queryInterface === root.interfaceName && root.isConnected) root.ipAddress = str;
            else if (root.isOpen) Qt.callLater(root.refreshIp);
        }
    }

    function refreshIp() {
        if (!isOpen || !isConnected || !interfaceName || getNetDetails.running) return;
        getNetDetails.queryInterface = interfaceName;
        getNetDetails.running = true;
    }

    // Rafraîchissement périodique de l'adresse IP espacé à 15s (l'adresse locale ne varie pas en continu)
    Timer {
        interval: 15000
        running: root.isOpen && root.isConnected
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshIp()
    }

    onIsConnectedChanged: {
        ipAddress = "";
        root.refreshIp();
    }
    onInterfaceNameChanged: {
        ipAddress = "";
        root.refreshIp();
    }

    ColumnLayout {
        id: contentColumn
        height: Math.max(implicitHeight, root.implicitHeight - root.contentPadding * 2)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            PopupGlyph { text: root.isWifi ? "󰖩" : "󰌘"; color: root.isConnected ? Theme.accent : Theme.textDisabled }
            PopupText { Layout.fillWidth: true; text: root.isConnected ? root.ssid : "Déconnecté"; font.pixelSize: 12; color: Theme.textSecondary }
            PopupText { visible: root.isConnected && root.isWifi; text: root.signal + " %"; font.pixelSize: 11; color: Theme.textSecondary }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.isConnected
            spacing: Theme.spacingLg
            PopupText { Layout.fillWidth: true; text: "↓ " + root.rxRate; font.pixelSize: 16; Accessible.name: "Réception : " + root.rxRate }
            PopupText { Layout.fillWidth: true; text: "↑ " + root.txRate; font.pixelSize: 16; Accessible.name: "Envoi : " + root.txRate }
        }
        Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            PopupText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                visible: root.isConnected
                text: root.ipAddress || "Indisponible"
                font.pixelSize: 11
                color: Theme.textSecondary
                Accessible.name: "Adresse locale : " + text
            }
            PopupIconButton { Layout.alignment: Qt.AlignTop; implicitWidth: 28; implicitHeight: 28; glyph: "󰛳"; description: "Connexions"; onClicked: { Quickshell.execDetached(["uwsm", "app", "--", "nm-connection-editor"]); root.close(); } }
            PopupIconButton { Layout.alignment: Qt.AlignTop; implicitWidth: 28; implicitHeight: 28; glyph: "󰆍"; description: "nmtui"; onClicked: { Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", "nmtui"]); root.close(); } }
            PopupIconButton { Layout.alignment: Qt.AlignTop; implicitWidth: 28; implicitHeight: 28; glyph: "󰒄"; description: "VPN"; onClicked: { Quickshell.execDetached(["sh", "-c", "if command -v mullvad-vpn >/dev/null 2>&1; then uwsm app -- mullvad-vpn; else notify-send -a Hyprland 'Dépendance manquante' 'mullvad-vpn est introuvable'; fi"]); root.close(); } }
        }
    }
}
