pragma Singleton
import Quickshell

// Lancement des programmes externes du bureau. Les outils facultatifs peuvent manquer (`--minimal`) :
// une notification le dit, au lieu d'un clic sans effet.
Singleton {
    id: root

    // À garder identique à `terminal` dans .config/hypr/programs.lua.
    readonly property string terminal: "kitty"

    function open(program: string, args: var): void {
        root.launch(program, [program].concat(args || []));
    }

    function openInTerminal(program: string): void {
        root.launch(program, [root.terminal, "--title", program, "-e", program]);
    }

    function launch(required: string, command: var): void {
        Quickshell.execDetached(["sh", "-c",
            "p=$1; shift; if command -v \"$p\" >/dev/null 2>&1; then exec uwsm app -- \"$@\"; fi; "
            + "exec notify-send -a Hyprland 'Dépendance manquante' \"$p est introuvable\"",
            "--", required].concat(command));
    }
}
