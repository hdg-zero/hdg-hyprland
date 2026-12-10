pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import "../theme"
import "SystemMetrics.js" as Metrics

// Singleton partagé de métriques système et réseau : évite de dupliquer les lectures /proc/*
// et l'introspection réseau lorsque plusieurs écrans affichent une barre d'état.
Singleton {
    id: root

    // --- CPU -----------------------------------------------------------------------------
    property int cpuUsage: 0
    property var lastCpuTotal: 0
    property var lastCpuIdle: 0

    FileView {
        id: procStat
        path: "/proc/stat"
        watchChanges: false
        preload: true
        onLoaded: root.consumeCpuStats()
    }

    function consumeCpuStats() {
        var parsed = Metrics.parseCpuStat(procStat.text(), root.lastCpuTotal, root.lastCpuIdle);
        if (!parsed.valid) return;
        if (parsed.usage !== null) root.cpuUsage = parsed.usage;
        root.lastCpuTotal = parsed.total;
        root.lastCpuIdle = parsed.idle;
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: procStat.reload()
    }

    // --- RAM -----------------------------------------------------------------------------
    property int memPercent: 0
    property string memUsedGb: "0"
    property string memTotalGb: "0"

    FileView {
        id: procMeminfo
        path: "/proc/meminfo"
        watchChanges: false
        preload: true
        onLoaded: root.consumeMemoryStats()
    }

    function consumeMemoryStats() {
        var parsed = Metrics.parseMemInfo(procMeminfo.text());
        if (!parsed.valid) return;
        root.memPercent = parsed.percent;
        root.memUsedGb = parsed.usedGb;
        root.memTotalGb = parsed.totalGb;
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: procMeminfo.reload()
    }

    // --- Réseau --------------------------------------------------------------------------
    property int detailSubscribers: 0
    property var lastAllRx: 0
    property var lastAllTx: 0
    property var lastAllTime: 0
    property var lastIfaceRx: 0
    property var lastIfaceTx: 0
    property var lastIfaceTime: 0
    property string totalSpeedFormatted: "0 o/s"
    property string rxRate: "—"
    property string txRate: "—"

    readonly property var activeDevice: {
        if (!Networking.devices || !Networking.devices.values) return null;
        var devs = Networking.devices.values;
        var wifiDev = null;
        var wiredDev = null;

        for (var i = 0; i < devs.length; i++) {
            var d = devs[i];
            if (!d) continue;
            var isConn = (d.connected || d.state === ConnectionState.Connected);
            if (d.type === DeviceType.Wifi) {
                if (isConn) return d;
                if (!wifiDev) wifiDev = d;
            } else if (d.type === DeviceType.Wired) {
                if (isConn && !wiredDev) wiredDev = d;
            }
        }

        if (wiredDev) return wiredDev;
        if (wifiDev) return wifiDev;
        return devs.length > 0 ? devs[0] : null;
    }

    readonly property bool isConnected: !!(activeDevice && (activeDevice.connected || activeDevice.state === ConnectionState.Connected))
    readonly property bool isWifi: !!(activeDevice && activeDevice.type === DeviceType.Wifi)
    readonly property bool isWired: !!(activeDevice && activeDevice.type === DeviceType.Wired)

    readonly property var connectedWifiNetwork: {
        if (!isWifi || !activeDevice || !activeDevice.networks || !activeDevice.networks.values) return null;
        var nets = activeDevice.networks.values;
        for (var i = 0; i < nets.length; i++) {
            if (nets[i] && (nets[i].connected || nets[i].state === ConnectionState.Connected)) {
                return nets[i];
            }
        }
        return null;
    }

    readonly property string ssid: (isWifi && connectedWifiNetwork && connectedWifiNetwork.name)
        ? connectedWifiNetwork.name
        : (isWired ? "Filaire" : "Wi-Fi")

    readonly property int signal: (isWifi && connectedWifiNetwork)
        ? Math.round(Math.max(0, Math.min(1, connectedWifiNetwork.signalStrength)) * 100)
        : 100

    readonly property string interfaceName: activeDevice ? activeDevice.name : ""

    onIsConnectedChanged: {
        lastIfaceTime = 0;
        rxRate = "—";
        txRate = "—";
    }

    onInterfaceNameChanged: {
        lastIfaceTime = 0;
        lastIfaceRx = 0;
        lastIfaceTx = 0;
        rxRate = "—";
        txRate = "—";
    }

    FileView {
        id: netDevFile
        path: "/proc/net/dev"
        watchChanges: false
        preload: true
        onLoaded: root.consumeNetworkStats()
    }

    function consumeNetworkStats() {
        var content = netDevFile.text();
        if (!content) return;

        var now = Date.now();
        var stats = Metrics.parseNetDev(content, root.interfaceName);

        if (root.lastAllTime > 0 && now > root.lastAllTime) {
            var deltaAllSec = (now - root.lastAllTime) / 1000.0;
            var allRxDelta = Math.max(0, stats.allRx - root.lastAllRx);
            var allTxDelta = Math.max(0, stats.allTx - root.lastAllTx);
            root.totalSpeedFormatted = Theme.formatSpeed((allRxDelta + allTxDelta) / deltaAllSec);
        }
        root.lastAllRx = stats.allRx;
        root.lastAllTx = stats.allTx;
        root.lastAllTime = now;

        if (root.isConnected && root.interfaceName !== "") {
            if (root.lastIfaceTime > 0 && now > root.lastIfaceTime) {
                var deltaIfaceSec = (now - root.lastIfaceTime) / 1000.0;
                var ifaceRxDelta = Math.max(0, stats.ifaceRx - root.lastIfaceRx);
                var ifaceTxDelta = Math.max(0, stats.ifaceTx - root.lastIfaceTx);
                root.rxRate = Theme.formatSpeed(ifaceRxDelta / deltaIfaceSec);
                root.txRate = Theme.formatSpeed(ifaceTxDelta / deltaIfaceSec);
            }
            root.lastIfaceRx = stats.ifaceRx;
            root.lastIfaceTx = stats.ifaceTx;
            root.lastIfaceTime = now;
        }
    }

    Timer {
        interval: root.detailSubscribers > 0 ? 1500 : 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: netDevFile.reload()
    }
}
