pragma Singleton
import Quickshell

// Lancement des programmes externes du bureau, chacun dans sa propre unité systemd. Un programme absent
// (installation `--minimal`) est signalé par une notification.
Singleton {
    id: root

    // À garder identique à `terminal` dans .config/hypr/programs.lua.
    readonly property string terminal: "kitty"

    function open(program: string, args: var): void {
        root.launch([program].concat(args || []));
    }

    function openInTerminal(program: string): void {
        root.launch(["--need", program, root.terminal, "--title", program, "-e", program]);
    }

    function launch(command: var, workingDirectory: var): void {
        Quickshell.execDetached({
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/launch-app.sh"].concat(command),
            workingDirectory: workingDirectory || ""
        });
    }
}
