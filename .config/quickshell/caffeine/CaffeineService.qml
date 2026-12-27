pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    // Conservé quand le shell se recharge ; repart à zéro avec la session.
    property alias active: persisted.active

    PersistentProperties {
        id: persisted
        reloadableId: "caffeine"
        property bool active: false
    }

    // Inhibiteur systemd natif actif en parallèle de l'IdleInhibitor Wayland :
    // garantit le maintien de l'écran allumé même lorsqu'une fenêtre plein écran
    // masque la barre (surface Wayland non visible).
    Process {
        id: systemdInhibitor
        command: ["systemd-inhibit", "--what=idle", "--who=Caffeine", "--why=Mode Caféine", "--mode=block", "sleep", "infinity"]
        running: root.active
    }

    function toggle(): void {
        setActive(!root.active);
    }

    function enable(): void {
        setActive(true);
    }

    function disable(): void {
        setActive(false);
    }

    function setActive(val: bool): void {
        if (root.active === val) return;
        root.active = val;
        notifyChange();
    }

    function notifyChange(): void {
        if (root.active) {
            // Rallume l'écran s'il était éteint ; la luminosité n'est rétablie que si hypridle
            // l'avait atténuée.
            Hyprland.dispatch('hl.dsp.dpms({ action = "enable" })');
            Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/idle-dim.sh", "restore"]);
            Quickshell.execDetached(["notify-send", "-a", "Caffeine", "-u", "normal", "☕ Mode Caféine activé", "L'écran ne se mettra plus en veille."]);
        } else {
            Quickshell.execDetached(["notify-send", "-a", "Caffeine", "-u", "normal", "☕ Mode Caféine désactivé", "Gestion normale de l'inactivité rétablie."]);
        }
    }

    // Raccourci clavier, lié dans binds.lua : Hyprland prévient le shell sans lancer de processus.
    GlobalShortcut {
        name: "caffeine"
        description: "Basculer le mode caféine"
        onPressed: root.toggle()
    }

    // Gestionnaire IPC dédié pour le mode caféine (quickshell ipc call caffeine toggle)
    IpcHandler {
        target: "caffeine"

        function toggle(): void {
            root.toggle();
        }

        function enable(): void {
            root.enable();
        }

        function disable(): void {
            root.disable();
        }

        function status(): string {
            return root.active ? "enabled" : "disabled";
        }
    }
}
