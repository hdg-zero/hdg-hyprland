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
        syncState();
    }

    Process {
        id: syncInitialState
        command: ["sh", "-c",
            "d=\"${XDG_RUNTIME_DIR:-/tmp}\"; mkdir -p \"$d\"; "
            + "state=$(cat \"$d/caffeine.state\" 2>/dev/null || true); "
            + "pid=$(cat \"$d/caffeine.pid\" 2>/dev/null || true); "
            + "if [ \"$state\" = \"enabled\" ] && [ -n \"$pid\" ] && kill -0 \"$pid\" 2>/dev/null; then "
            + "kill \"$pid\" 2>/dev/null || true; rm -f \"$d/caffeine.pid\"; echo takeover; "
            + "else rm -f \"$d/caffeine.pid\"; printf '%s' disabled > \"$d/caffeine.state\"; echo disabled; fi"]
        stdout: StdioCollector { id: initialStateOut }
        onExited: {
            if (initialStateOut.text.trim() === "takeover") {
                root.active = true;
            }
        }
    }

    Component.onCompleted: if (!root.active) syncInitialState.running = true

    function writeStateFile(): void {
        var stateStr = root.active ? "enabled" : "disabled";
        if (root.active) {
            Quickshell.execDetached(["sh", "-c",
                "d=\"${XDG_RUNTIME_DIR:-/tmp}\"; mkdir -p \"$d\" && printf '%s' \"$1\" > \"$d/caffeine.state\"",
                "--", stateStr]);
        } else {
            Quickshell.execDetached(["sh", "-c",
                "d=\"${XDG_RUNTIME_DIR:-/tmp}\"; mkdir -p \"$d\" && printf '%s' \"$1\" > \"$d/caffeine.state\"; "
                + "if [ -f \"$d/caffeine.pid\" ]; then p=$(cat \"$d/caffeine.pid\" 2>/dev/null || true); "
                + "[ -n \"$p\" ] && kill \"$p\" 2>/dev/null || true; rm -f \"$d/caffeine.pid\"; fi",
                "--", stateStr]);
        }
    }

    function syncState(): void {
        writeStateFile();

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
