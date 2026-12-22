pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../components"

// Explorateur de l'historique cliphist : clic = recopier l'entrée, clic milieu = la supprimer.
ModulePopup {
    id: root

    // Nombre d'entrées affichées (les plus récentes d'abord, ordre de `cliphist list`).
    readonly property int maxEntries: 40
    property var entries: []
    property bool wipeArmed: false

    Timer {
        id: wipeArmTimer
        interval: 3000
        repeat: false
        onTriggered: root.wipeArmed = false
    }

    cardWidth: 340
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    function refresh() {
        if (!listProc.running) listProc.running = true;
    }

    // Chaque entrée est la ligne brute de `cliphist list` (« id<TAB>aperçu ») : decode et
    // delete la relisent telle quelle sur stdin, passée en argument pour éviter toute injection.
    function copyEntry(line) {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "--", line]);
        root.close();
    }

    function deleteEntry(line) {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist delete", "--", line]);
        root.entries = root.entries.filter(function(e) { return e !== line; });
    }

    function wipe() {
        root.wipeArmed = false;
        wipeArmTimer.stop();
        Quickshell.execDetached(["cliphist", "wipe"]);
        root.entries = [];
    }

    onIsOpenChanged: {
        if (isOpen) {
            refresh();
        } else {
            root.wipeArmed = false;
            wipeArmTimer.stop();
        }
    }
    Component.onCompleted: refresh()

    Process {
        id: listProc
        command: ["cliphist", "list"]
        stdout: StdioCollector { id: listOut }
        onExited: {
            var lines = listOut.text.split("\n").filter(function(l) { return l.indexOf("\t") > 0; });
            root.entries = lines.slice(0, root.maxEntries);
        }
    }

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            PopupText {
                Layout.fillWidth: true
                text: "Presse-papiers"
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
            PopupIconButton {
                glyph: "󰩺"
                description: root.wipeArmed ? "Cliquer à nouveau pour tout effacer" : "Tout effacer"
                enabled: root.entries.length > 0
                selected: root.wipeArmed
                destructive: root.wipeArmed
                onClicked: {
                    if (!root.wipeArmed) {
                        root.wipeArmed = true;
                        wipeArmTimer.restart();
                        return;
                    }
                    root.wipe();
                }
            }
        }

        PopupText {
            visible: root.entries.length === 0
            text: "Historique vide"
            font.pixelSize: 12
            opacity: 0.6
        }

        ListView {
            id: historyList
            reuseItems: true
            visible: root.entries.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(360, root.entries.length * 30)
            model: root.entries
            spacing: 2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            delegate: Rectangle {
                id: entryItem
                required property var modelData

                readonly property string preview: {
                    var tab = modelData.indexOf("\t");
                    return (tab >= 0 ? modelData.slice(tab + 1) : modelData).replace(/\s+/g, " ").trim();
                }
                readonly property bool isImage: preview.indexOf("[[ binary data") === 0

                width: historyList.width
                height: 28
                radius: height / 2
                color: "transparent"
                Accessible.name: preview

                SelectionLens { anchors.fill: parent; shown: entryMouse.containsMouse }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 7
                    anchors.rightMargin: 7
                    spacing: Theme.spacingMd

                    PopupGlyph {
                        text: entryItem.isImage ? "󰋩" : "󰅍"
                        font.pixelSize: 13
                        opacity: 0.7
                    }

                    PopupText {
                        Layout.fillWidth: true
                        text: entryItem.preview
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                MouseArea {
                    id: entryMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton

                    onClicked: function(mouse) {
                        if (mouse.button === Qt.MiddleButton) root.deleteEntry(entryItem.modelData);
                        else root.copyEntry(entryItem.modelData);
                    }
                }
            }
        }

        PopupText {
            visible: root.entries.length > 0
            text: "Clic : recopier · milieu : suppr. · ':' lanceur"
            font.pixelSize: 11
            color: Theme.textDisabled
        }
    }
}
