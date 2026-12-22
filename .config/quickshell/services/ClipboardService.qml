pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../launcher/LauncherLogic.js" as LauncherLogic

// Historique du presse-papiers (cliphist), partagé par la popup de la barre et le lanceur.
// `raw` est la ligne brute de `cliphist list` : decode et delete la relisent telle quelle sur
// stdin. Elle est passée en argument, jamais insérée dans la commande.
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
        if (raw) Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "--", raw]);
    }

    function copyText(text: string): void {
        if (text) Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "--", text]);
    }

    function remove(raw: string): void {
        if (!raw) return;
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist delete", "--", raw]);
        root.entries = root.entries.filter(function(entry) { return entry.raw !== raw; });
    }

    function wipe(): void {
        Quickshell.execDetached(["cliphist", "wipe"]);
        root.entries = [];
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
