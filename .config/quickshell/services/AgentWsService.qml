pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Session de l'agent IA (https://github.com/hdg-zero/agent-ws), facultative. Sans sa configuration, aucune
// commande n'est lancée et la barre n'affiche rien.
Singleton {
    id: root

    /** "running", "idle" (conteneur arrêté, compte encore actif), "stopped", ou vide si inconnu. */
    property string status: ""
    readonly property bool available: config.loaded

    function openSession(): void {
        Programs.open("agent-ws", ["terminal"]);
    }

    // Dans un terminal : agent-stop appelle sudo, qui peut demander le mot de passe.
    function closeSession(): void {
        Programs.openInTerminal("agent-stop");
    }

    // Lancé au survol de l'icône, pas périodiquement : l'état ne sert qu'à la popup.
    function refresh(): void {
        if (config.loaded) statusProcess.running = true;
    }

    function readStatus(text: string): string {
        try {
            const result = JSON.parse(text);
            return result.configured ? result.state : "";
        } catch (error) {
            return "";
        }
    }

    FileView {
        id: config
        path: "/etc/agent-ia-env.conf"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    Process {
        id: statusProcess
        command: ["agent-ws", "status", "--json"]
        stdout: StdioCollector { id: statusOutput }
        onExited: function(exitCode) {
            root.status = exitCode === 0 ? root.readStatus(statusOutput.text) : "";
        }
    }
}
