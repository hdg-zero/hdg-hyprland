pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../bar"
import "../notifications"
import "../services"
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
    // Dernières valeurs connues.
    property int lastVolume: -1
    property bool lastMuted: false
    property bool lastMicMuted: false
    property int lastBrightness: -1

    // Rien pendant le démarrage, ni quand le panneau montre déjà les réglages.
    // Ni juste après un changement de sortie ou de micro : ses valeurs arrivent alors une à une.
    readonly property bool enabled: armed && !settleTimer.running && !NotificationService.panelVisible

    function syncBaselines(): void {
        root.lastVolume = AudioService.volumePercent;
        root.lastMuted = AudioService.muted;
        root.lastMicMuted = AudioService.micMuted;
        root.lastBrightness = BacklightService.percent;
    }

    function showVolume(): void {
        if (!root.enabled) return;
        const percent = AudioService.volumePercent;
        const isMuted = AudioService.muted;
        root.show(AudioService.volumeGlyph(percent, isMuted || percent === 0),
            isMuted ? "Volume coupé" : "Volume",
            percent, percent > 100 ? AudioService.maxPercent : 100, isMuted, percent > 100, true);
    }

    function showMicrophone(): void {
        if (!root.enabled) return;
        const isMuted = AudioService.micMuted;
        root.show(isMuted ? "󰍭" : "󰍬", isMuted ? "Micro coupé" : "Micro actif",
            isMuted ? 0 : 100, 100, isMuted, false, false);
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
        id: settleTimer
        interval: 400
    }

    Timer {
        id: hideTimer
        interval: 1600
        repeat: false
        onTriggered: root.visible = false
    }

    Connections {
        target: AudioService

        function onSinkChanged() { settleTimer.restart(); }
        function onSourceChanged() { settleTimer.restart(); }

        function onVolumePercentChanged() {
            if (AudioService.volumePercent === root.lastVolume) return;
            root.lastVolume = AudioService.volumePercent;
            // Différé : lors d'un changement de sortie, sa valeur arrive avant onSinkChanged.
            Qt.callLater(root.showVolume);
        }

        function onMutedChanged() {
            if (AudioService.muted === root.lastMuted) return;
            root.lastMuted = AudioService.muted;
            Qt.callLater(root.showVolume);
        }

        function onMicMutedChanged() {
            if (AudioService.micMuted === root.lastMicMuted) return;
            root.lastMicMuted = AudioService.micMuted;
            Qt.callLater(root.showMicrophone);
        }
    }

    Connections {
        target: BacklightService

        function onPercentChanged() {
            var pct = BacklightService.percent;
            if (pct === root.lastBrightness) return;
            root.lastBrightness = pct;
            // L'atténuation automatique et son rétablissement ne sont pas des réglages.
            if (!root.enabled || IdleService.quiet) return;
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
