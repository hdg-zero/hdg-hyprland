pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../session"

// Singleton partagé de luminosité : lit directement /sys/class/backlight/*/brightness
// via FileView asynchrone (zéro fork périodique par écran).
Singleton {
    id: root

    property string deviceDir: ""
    property int maxBrightness: 100
    property int percent: 100
    readonly property bool available: deviceDir !== ""

    Process {
        id: detectBacklight
        command: ["sh", "-c", "for d in /sys/class/backlight/*; do [ -r \"$d/brightness\" ] && [ -r \"$d/max_brightness\" ] && { printf '%s\\n' \"$d\"; break; }; done"]
        stdout: StdioCollector { id: detectOut }
        onExited: {
            var dir = detectOut.text.trim();
            if (dir !== "") {
                root.deviceDir = dir;
            }
        }
    }

    Component.onCompleted: detectBacklight.running = true

    FileView {
        id: maxBrightnessFile
        path: root.deviceDir !== "" ? root.deviceDir + "/max_brightness" : ""
        watchChanges: false
        preload: true
        printErrors: false
        onLoaded: {
            var parsed = parseInt((maxBrightnessFile.text() || "").trim(), 10);
            if (!isNaN(parsed) && parsed > 0) {
                root.maxBrightness = parsed;
                root.consumeSysfs();
            }
        }
    }

    FileView {
        id: brightnessFile
        path: root.deviceDir !== "" ? root.deviceDir + "/brightness" : ""
        watchChanges: true
        preload: true
        printErrors: false
        onLoaded: root.consumeSysfs()
        onFileChanged: reload()
    }

    function consumeSysfs() {
        if (root.deviceDir === "" || root.maxBrightness <= 0) return;
        var cur = parseInt((brightnessFile.text() || "").trim(), 10);
        if (isNaN(cur)) return;
        root.percent = Math.max(1, Math.min(100, Math.round((cur / root.maxBrightness) * 100)));
    }

    // Repli léger partagé pour les pilotes noyau dont sysfs n'émet pas d'événement inotify.
    Timer {
        interval: 15000
        running: root.deviceDir !== "" && !IdleService.idle
        repeat: true
        onTriggered: brightnessFile.reload()
    }

    // Regroupement des écritures pendant le glissement du curseur (40 ms).
    Timer {
        id: setDebounce
        interval: 40
        repeat: false
        property int pendingPct: 100
        onTriggered: {
            Quickshell.execDetached(["brightnessctl", "set", pendingPct + "%"]);
        }
    }

    function refresh() {
        if (root.deviceDir !== "") {
            brightnessFile.reload();
        }
    }

    function setPercent(pct) {
        var clamped = Math.max(5, Math.min(100, Math.round(pct)));
        root.percent = clamped;
        setDebounce.pendingPct = clamped;
        setDebounce.restart();
    }

    function adjust(delta) {
        if (!delta) return;
        var step = Math.abs(Math.round(delta));
        if (delta > 0) {
            Quickshell.execDetached(["brightnessctl", "set", "+" + step + "%"]);
            root.percent = Math.min(100, root.percent + step);
        } else {
            Quickshell.execDetached(["brightnessctl", "set", step + "%-", "-n", "1%"]);
            root.percent = Math.max(1, root.percent - step);
        }
    }
}
