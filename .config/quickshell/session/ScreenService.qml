pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Choix de l'écran des fenêtres à la demande (lanceur, panneau, toasts, OSD).
Singleton {
    id: root

    // Écran à retenir au moment de l'ouverture : le nom est ensuite conservé par l'appelant,
    // pour que la fenêtre ne suive pas le pointeur d'un écran à l'autre.
    function focusedName(): string {
        return Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
    }

    // Vrai si `screen` doit afficher la fenêtre ouverte sur `name`. Si cet écran a été
    // débranché depuis, le premier écran restant prend le relais.
    function isTarget(screen: var, name: string): bool {
        if (!screen) return false;
        var screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++) {
            if (screens[i].name === name) return screen.name === name;
        }
        return screens.length > 0 && screen.name === screens[0].name;
    }
}
