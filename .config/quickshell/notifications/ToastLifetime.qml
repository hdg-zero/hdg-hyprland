import QtQuick

// Le compte à rebours appartient au service : recréer une carte ne le réinitialise pas.
QtObject {
    id: root
    property int durationMs: 0
    property real remainingMs: durationMs
    property bool paused: false
    property bool stopped: false
    property bool finishing: false
    property bool initialized: false
    property double deadlineMs: 0
    signal expired()

    readonly property bool counting: initialized && durationMs > 0 && !paused && !stopped && !finishing

    // Laisser finir le fondu avant que le service ne retire la carte.
    property Timer exitDelay: Timer {
        interval: 150
        onTriggered: { if (!root.stopped) root.expired(); }
    }
    // Appelé par la minuterie commune du service.
    function updateRemaining() {
        remainingMs = Math.max(0, Math.min(durationMs, deadlineMs - Date.now()));
        if (remainingMs <= 0 && !finishing && !stopped) {
            finishing = true;
            exitDelay.start();
        }
    }
    function stop() { stopped = true; exitDelay.stop(); }
    onPausedChanged: {
        if (!initialized || stopped || finishing || durationMs <= 0) return;
        if (paused) updateRemaining();
        else deadlineMs = Date.now() + remainingMs;
    }
    Component.onCompleted: {
        deadlineMs = Date.now() + durationMs;
        initialized = true;
    }
}
