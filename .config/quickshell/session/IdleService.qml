pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

// Inactivité de la session, vue du shell.
Singleton {
    id: root

    // Vrai pendant l'inactivité, puis 1,5 s après la reprise : le temps que hypridle
    // rétablisse la luminosité.
    readonly property bool quiet: monitor.isIdle || resumeTimer.running

    // Seuil placé juste avant l'atténuation par hypridle (150 s, voir hypridle.conf).
    IdleMonitor {
        id: monitor
        timeout: 145
        respectInhibitors: true
        onIsIdleChanged: if (!isIdle) resumeTimer.restart()
    }

    Timer {
        id: resumeTimer
        interval: 1500
    }
}
