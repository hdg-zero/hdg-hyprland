pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme"
import "../../components"
import "../../session"

// Menu d'énergie avec confirmation en 2 clics pour toutes les actions destructives
// (Déconnexion, Redémarrer, Éteindre).
ModulePopup {
    id: root

    property int armedIndex: -1

    cardWidth: 220
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    onIsOpenChanged: {
        if (!isOpen) {
            armedIndex = -1;
            armTimer.stop();
        }
    }

    Timer {
        id: armTimer
        interval: 3000
        repeat: false
        onTriggered: root.armedIndex = -1
    }

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingXs

        Repeater {
            model: [
                { label: "Verrouiller", glyph: "󰌾", confirm: false, destructive: false, action: function() { SessionService.lock(); } },
                { label: "Veille", glyph: "󰤄", confirm: false, destructive: false, action: function() { SessionService.suspend(); } },
                { label: "Déconnexion", glyph: "󰍃", confirm: true, destructive: true, action: function() { SessionService.logout(); } },
                { label: "Redémarrer", glyph: "󰜉", confirm: true, destructive: true, action: function() { SessionService.reboot(); } },
                { label: "Éteindre", glyph: "⏻", confirm: true, destructive: true, action: function() { SessionService.shutdown(); } }
            ]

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
                    root.armedIndex = -1;
                    armTimer.stop();
                    root.close();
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
}
