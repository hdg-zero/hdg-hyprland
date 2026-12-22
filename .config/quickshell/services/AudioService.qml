pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Sortie et micro par défaut, sans processus externe. Seul fichier du shell qui parle à PipeWire.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink ?? Pipewire.preferredDefaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinkAudio: sink?.audio ?? null
    readonly property var sourceAudio: source?.audio ?? null

    readonly property bool available: sinkAudio !== null
    readonly property bool muted: sinkAudio?.muted ?? false
    readonly property int volumePercent: Math.max(0, Math.round((sinkAudio?.volume ?? 0) * 100))
    readonly property bool bluetooth: isBluetooth(sink)
    readonly property bool micMuted: sourceAudio?.muted ?? false

    // Au-delà de 100 %, PipeWire amplifie le signal.
    readonly property int maxPercent: 150

    // Sorties matérielles, triées par nom affiché.
    readonly property var sinks: Pipewire.nodes.values
        .filter(function(node) { return node && node.audio && node.isSink && !node.isStream; })
        .sort(function(a, b) {
            return root.sinkLabel(a).toLowerCase().localeCompare(root.sinkLabel(b).toLowerCase());
        })

    // Les propriétés d'un nœud (volume, périphérique) ne sont tenues à jour que s'il est suivi.
    PwObjectTracker {
        objects: root.sinks.concat([root.sink, root.source])
    }

    function setVolumePercent(percent: real): void {
        if (!root.sinkAudio) return;
        root.sinkAudio.volume = Math.max(0, Math.min(root.maxPercent, percent)) / 100;
    }

    function toggleMute(): void {
        if (root.sinkAudio) root.sinkAudio.muted = !root.sinkAudio.muted;
    }

    function toggleMicMute(): void {
        if (root.sourceAudio) root.sourceAudio.muted = !root.sourceAudio.muted;
    }

    function selectSink(node: var): void {
        Pipewire.preferredDefaultAudioSink = node;
    }

    function openMixer(): void {
        Quickshell.execDetached(["uwsm", "app", "--", "pavucontrol", "-t", "3"]);
    }

    function volumeGlyph(percent: int, isMuted: bool): string {
        if (isMuted) return "󰝟";
        if (percent >= 60) return "󰕾";
        if (percent >= 20) return "󰖀";
        return "󰕿";
    }

    function sinkLabel(node: var): string {
        return node?.nickname || node?.description || node?.name || "Sortie audio";
    }

    function isBluetooth(node: var): bool {
        if (!node) return false;
        const properties = node.properties ?? {};
        return properties["device.api"] === "bluez5" || properties["device.bus"] === "bluetooth"
            || (node.name || "").toLowerCase().includes("bluez")
            || (node.description || "").toLowerCase().includes("bluetooth");
    }

    function sinkGlyph(node: var): string {
        if (isBluetooth(node)) return "󰂯";
        const name = (node?.name || "").toLowerCase();
        const text = (node?.description || "").toLowerCase() + " " + (node?.nickname || "").toLowerCase();
        if (/headphone|headset|casque/.test(text)) return "󰋋";
        if (name.includes("hdmi") || /hdmi|displayport/.test(text)) return "󰍹";
        return "󰕾";
    }
}
