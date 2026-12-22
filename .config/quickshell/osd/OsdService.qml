pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../bar"
import "../notifications"
import "../session"

// Service central de l'OSD flottant (volume, muet, micro, luminosité).
// Un délai d'armement au démarrage empêche tout flash intempestif lors de
// l'initialisation asynchrone de PipeWire et de BacklightService.
Singleton {
    id: root

    property bool visible: false
    property string screenName: ""
    property string glyph: ""
    property string label: ""
    property int value: 0
    property int maxValue: 100
    property bool muted: false
    property bool overdrive: false
    property bool hasBar: true

    property bool armed: false
    property var lastSink: null
    property var lastSource: null
    property int lastVol: -1
    property bool lastSinkMuted: false
    property bool lastMicMuted: false
    property int lastBrightness: -1

    PwObjectTracker {
        objects: [
            Pipewire.defaultAudioSink,
            Pipewire.defaultAudioSource
        ]
    }

    readonly property var sink: Pipewire.defaultAudioSink ?? Pipewire.preferredDefaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property var sourceAudio: source ? source.audio : null

    function currentVolumePercent() {
        if (!sinkAudio || sinkAudio.volume === undefined) return -1;
        return Math.max(0, Math.round(sinkAudio.volume * 100));
    }

    function volumeGlyph(pct, isMuted) {
        if (isMuted || pct === 0) return "󰝟";
        if (pct >= 60) return "󰕾";
        if (pct >= 20) return "󰖀";
        return "󰕿";
    }

    function syncBaselines() {
        root.lastSink = root.sink;
        root.lastSource = root.source;
        root.lastVol = root.currentVolumePercent();
        root.lastSinkMuted = !!(root.sinkAudio && root.sinkAudio.muted);
        root.lastMicMuted = !!(root.sourceAudio && root.sourceAudio.muted);
        root.lastBrightness = BacklightService.percent;
    }

    function show(glyphChar, titleText, val, maxVal, isMuted, isOverdrive, showBar) {
        root.glyph = glyphChar;
        root.label = titleText;
        root.value = val;
        root.maxValue = maxVal > 0 ? maxVal : 100;
        root.muted = !!isMuted;
        root.overdrive = !!isOverdrive;
        root.hasBar = showBar !== false;
        if (!root.visible) root.screenName = ScreenService.focusedName();
        root.visible = true;
        hideTimer.restart();
    }

    function hide() {
        hideTimer.stop();
        root.visible = false;
    }

    Timer {
        id: armTimer
        interval: 800
        running: true
        repeat: false
        onTriggered: {
            root.syncBaselines();
            root.armed = true;
        }
    }

    Timer {
        id: hideTimer
        interval: 1600
        repeat: false
        onTriggered: root.visible = false
    }

    onSinkChanged: {
        root.lastSink = root.sink;
        root.lastVol = root.currentVolumePercent();
        root.lastSinkMuted = !!(root.sinkAudio && root.sinkAudio.muted);
    }

    onSourceChanged: {
        root.lastSource = root.source;
        root.lastMicMuted = !!(root.sourceAudio && root.sourceAudio.muted);
    }

    Connections {
        target: root.sinkAudio

        function onVolumeChanged() {
            var pct = root.currentVolumePercent();
            if (pct < 0 || pct === root.lastVol) return;
            root.lastVol = pct;
            if (!root.armed || NotificationService.panelVisible) return;
            var isMuted = !!(root.sinkAudio && root.sinkAudio.muted);
            root.show(
                root.volumeGlyph(pct, isMuted),
                isMuted ? "Volume coupé" : "Volume",
                pct,
                pct > 100 ? 150 : 100,
                isMuted,
                pct > 100,
                true
            );
        }

        function onMutedChanged() {
            var isMuted = !!(root.sinkAudio && root.sinkAudio.muted);
            if (isMuted === root.lastSinkMuted) return;
            root.lastSinkMuted = isMuted;
            if (!root.armed || NotificationService.panelVisible) return;
            var pct = Math.max(0, root.currentVolumePercent());
            root.show(
                root.volumeGlyph(pct, isMuted),
                isMuted ? "Volume coupé" : "Volume",
                pct,
                pct > 100 ? 150 : 100,
                isMuted,
                pct > 100,
                true
            );
        }
    }

    Connections {
        target: root.sourceAudio

        function onMutedChanged() {
            var isMuted = !!(root.sourceAudio && root.sourceAudio.muted);
            if (isMuted === root.lastMicMuted) return;
            root.lastMicMuted = isMuted;
            if (!root.armed || NotificationService.panelVisible) return;
            root.show(
                isMuted ? "󰍭" : "󰍬",
                isMuted ? "Micro coupé" : "Micro actif",
                isMuted ? 0 : 100,
                100,
                isMuted,
                false,
                false
            );
        }
    }

    Connections {
        target: BacklightService

        function onPercentChanged() {
            var pct = BacklightService.percent;
            if (pct === root.lastBrightness) return;
            root.lastBrightness = pct;
            // L'atténuation automatique et son rétablissement ne sont pas des réglages.
            if (!root.armed || NotificationService.panelVisible || IdleService.quiet) return;
            root.show("󰃠", "Luminosité", pct, 100, false, false, true);
        }
    }

    IpcHandler {
        target: "osd"

        function hide(): void {
            root.hide();
        }
    }
}
