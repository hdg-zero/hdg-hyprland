import QtQuick
import Quickshell
import Quickshell.Hyprland

// Filet de sécurité quand le dernier écran actif disparaît. Avec le profil « Externe seul »,
// l'écran interne reste désactivé quand on débranche l'externe : recharger la configuration
// le réactive.
// https://forum.hypr.land/t/recovery-from-zero-monitors-clamshell-mode-setup/1658
Scope {
    id: root

    function hasUsableScreen(): bool {
        var screens = Quickshell.screens;
        for (var i = 0; i < screens.length; i++) {
            if (screens[i].name && screens[i].name !== "FALLBACK") return true;
        }
        return false;
    }

    Timer {
        id: recoveryTimer
        interval: 500
        onTriggered: {
            if (!root.hasUsableScreen()) Quickshell.execDetached(["hyprctl", "reload"]);
        }
    }

    Connections {
        target: Quickshell
        function onScreensChanged() { recoveryTimer.restart(); }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "monitorremoved") recoveryTimer.restart();
        }
    }
}
