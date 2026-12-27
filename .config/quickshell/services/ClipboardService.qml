pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../launcher/LauncherLogic.js" as LauncherLogic

// Historique du presse-papiers (cliphist), partagé par la popup de la barre et le lanceur.
// `raw` est la ligne brute de `cliphist list` : decode et delete la relisent telle quelle sur
// l'entrée standard. Le contenu copié n'est jamais un argument de commande : tout compte de la
// machine pourrait le lire dans /proc, et sa taille serait limitée à 128 Ko.
Singleton {
    id: root

    property var entries: []
    readonly property alias loading: listProcess.running

    // Les plus récentes d'abord. Rien n'est gardé en mémoire une fois les listes fermées.
    readonly property int maxEntries: 200
    readonly property int maxShown: 40

    function refresh(): void {
        listProcess.running = true;
    }

    function clearCache(): void {
        root.entries = [];
    }

    function filter(query: string): var {
        return LauncherLogic.filterClipboardEntries(root.entries, query, root.maxShown);
    }

    function copy(raw: string): void {
        if (raw) root.feed(["sh", "-c", "cliphist decode | wl-copy"], raw);
    }

    function copyText(text: string): void {
        if (text) root.feed(["wl-copy"], text);
    }

    function remove(raw: string): void {
        if (!raw) return;
        root.feed(["cliphist", "delete"], raw);
        root.entries = root.entries.filter(function(entry) { return entry.raw !== raw; });
    }

    function wipe(): void {
        Quickshell.execDetached(["cliphist", "wipe"]);
        root.entries = [];
    }

    // Commandes en attente, exécutées l'une après l'autre : plusieurs suppressions peuvent se suivre
    // plus vite que cliphist ne se termine.
    readonly property var pending: []

    function feed(command: var, input: string): void {
        root.pending.push({ command: command, input: input });
        root.runNext();
    }

    function runNext(): void {
        if (feeder.running || root.pending.length === 0) return;
        const job = root.pending.shift();
        feeder.command = job.command;
        feeder.input = job.input;
        feeder.stdinEnabled = true;
        feeder.running = true;
    }

    Process {
        id: feeder
        property string input: ""

        onStarted: {
            write(input);
            input = "";
            // Ferme l'entrée standard : la commande sait que tout est arrivé.
            stdinEnabled = false;
        }
        onRunningChanged: if (!running) root.runNext()
    }

    Process {
        id: listProcess
        command: ["cliphist", "list"]
        stdout: StdioCollector { id: listOutput }
        onExited: function(exitCode) {
            root.entries = exitCode === 0
                ? LauncherLogic.parseClipboardEntries(listOutput.text, root.maxEntries) : [];
        }
    }
}
