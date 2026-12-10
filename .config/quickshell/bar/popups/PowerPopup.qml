import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../theme"
import "../../components"
import "../../session"

ModulePopup {
    id: root
    property bool shutdownArmed: false
    cardWidth: 220
    cardHeight: contentColumn.implicitHeight + PopupStyle.padding * 2
    onIsOpenChanged: {
        if (!isOpen) {
            shutdownArmed = false;
            shutdownArmTimer.stop();
        }
    }
    Timer {
        id: shutdownArmTimer
        interval: 3000
        repeat: false
        onTriggered: root.shutdownArmed = false
    }
    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingXs
        Repeater {
            model: [
                { label: "Verrouiller", glyph: "󰌾", action: function() { SessionService.lock(); } },
                { label: "Veille", glyph: "󰤄", action: function() { SessionService.suspend(); } },
                { label: "Déconnexion", glyph: "󰍃", action: function() { SessionService.logout(); } },
                { label: "Redémarrer", glyph: "󰜉", action: function() { SessionService.reboot(); } },
                { label: "Éteindre", glyph: "⏻", action: function() { SessionService.shutdown(); } }
            ]
            delegate: Button {
                id: action
                required property var modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: 34
                padding: 7
                Accessible.name: (action.index === 4 && root.shutdownArmed) ? "Confirmer l'extinction" : modelData.label
                onClicked: {
                    if (action.index === 4 && !root.shutdownArmed) {
                        root.shutdownArmed = true;
                        shutdownArmTimer.restart();
                        return;
                    }
                    root.shutdownArmed = false;
                    shutdownArmTimer.stop();
                    root.close();
                    modelData.action();
                }
                contentItem: RowLayout {
                    spacing: Theme.spacingMd
                    PopupGlyph { text: action.modelData.glyph; font.pixelSize: 17; color: action.index === 4 ? PopupStyle.destructive : Theme.textSecondary }
                    PopupText { Layout.fillWidth: true; text: (action.index === 4 && root.shutdownArmed) ? "Confirmer ?" : action.modelData.label; font.pixelSize: 12; color: action.index === 4 ? PopupStyle.destructive : Theme.textPrimary }
                }
                background: Item {
                    SelectionLens { anchors.fill: parent; shown: action.hovered || action.visualFocus || (action.index === 4 && root.shutdownArmed); tint: action.index === 4 ? PopupStyle.destructive : Theme.accent }
                }
            }
        }
    }
}
