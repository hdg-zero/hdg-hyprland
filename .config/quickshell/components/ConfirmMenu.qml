pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"

// Liste d'actions d'une popup de la barre. Une entrée `confirm` demande un second clic dans les 3 s.
// Entrées : { label, glyph, confirm, destructive, action }.
ColumnLayout {
    id: root

    /** Popup qui contient le menu : fermée par chaque action. */
    required property ModulePopup popup
    property var entries: []
    property int armedIndex: -1

    spacing: Theme.spacingXs

    function disarm(): void {
        armedIndex = -1;
        armTimer.stop();
    }

    onEntriesChanged: disarm()

    Connections {
        target: root.popup
        function onIsOpenChanged() { if (!root.popup.isOpen) root.disarm(); }
    }

    Timer {
        id: armTimer
        interval: 3000
        repeat: false
        onTriggered: root.armedIndex = -1
    }

    Repeater {
        model: root.entries

        delegate: Button {
            id: entry
            required property var modelData
            required property int index
            readonly property bool isArmed: root.armedIndex === index

            Layout.fillWidth: true
            implicitHeight: 34
            padding: 7
            Accessible.name: isArmed ? ("Confirmer : " + modelData.label) : modelData.label

            onClicked: {
                if (modelData.confirm && !isArmed) {
                    root.armedIndex = entry.index;
                    armTimer.restart();
                    return;
                }
                root.disarm();
                root.popup.close();
                modelData.action();
            }

            contentItem: RowLayout {
                spacing: Theme.spacingMd

                PopupGlyph {
                    text: entry.modelData.glyph
                    font.pixelSize: 17
                    color: (entry.modelData.destructive && entry.isArmed)
                        ? Theme.danger
                        : (entry.modelData.destructive ? Theme.warning : Theme.textSecondary)
                }

                PopupText {
                    Layout.fillWidth: true
                    text: entry.isArmed ? "Confirmer ?" : entry.modelData.label
                    font.pixelSize: 12
                    color: entry.isArmed ? Theme.danger : Theme.textPrimary
                }
            }

            background: Item {
                SelectionLens {
                    anchors.fill: parent
                    shown: entry.hovered || entry.visualFocus || entry.isArmed
                    tint: entry.isArmed ? Theme.danger : Theme.accent
                }
            }
        }
    }
}
