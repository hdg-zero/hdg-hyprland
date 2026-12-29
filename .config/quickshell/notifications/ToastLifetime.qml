import QtQuick

// Le compte à rebours appartient au service : recréer une carte ne le réinitialise pas.
// Une seule échéance par toast, sans relecture périodique : la carte anime sa jauge elle-même.
QtObject {
    id: root
    property int durationMs: 0
    property bool paused: false
    property bool stopped: false
    property bool finishing: false
    property bool initialized: false
    // Temps restant au dernier départ ou au dernier arrêt ; timeLeft() donne la valeur courante.
    property real remainingMs: durationMs
    property double deadlineMs: 0
    signal expired()
    // Émis une fois remainingMs et deadlineMs à jour, au départ comme à l'arrêt du décompte.
    signal countdownChanged()

    readonly property bool counting: initialized && durationMs > 0 && !paused && !stopped && !finishing

    property Timer expiry: Timer { onTriggered: root.finish() }
    // Laisser finir le fondu avant que le service ne retire la carte.
    property Timer exitDelay: Timer {
        interval: 150
        onTriggered: { if (!root.stopped) root.expired(); }
    }
    function timeLeft(): real {
        return expiry.running ? Math.max(0, Math.min(durationMs, deadlineMs - Date.now())) : remainingMs;
    }
    function finish() {
        remainingMs = 0;
        finishing = true;
        exitDelay.start();
    }
    function stop() { stopped = true; exitDelay.stop(); }
    onCountingChanged: {
        if (counting) {
            deadlineMs = Date.now() + remainingMs;
            expiry.interval = Math.max(1, Math.round(remainingMs));
            expiry.start();
        } else {
            remainingMs = timeLeft();
            expiry.stop();
        }
        countdownChanged();
    }
    Component.onCompleted: initialized = true
}
