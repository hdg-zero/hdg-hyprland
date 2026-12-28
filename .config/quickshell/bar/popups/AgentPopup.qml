import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../../components"
import "../../services"

// Session de l'agent IA : état, ouverture d'un terminal et arrêt complet (deux clics).
ModulePopup {
    id: root

    readonly property var openEntry: ({
        label: "Ouvrir un terminal", glyph: "󰆍", confirm: false, destructive: false,
        action: function() { AgentWsService.openSession(); }
    })
    readonly property var closeEntry: ({
        label: "Fermer la session", glyph: "󰍃", confirm: true, destructive: true,
        action: function() { AgentWsService.closeSession(); }
    })

    cardWidth: 220
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingXs

        PopupText {
            Layout.fillWidth: true
            Layout.leftMargin: 7
            text: {
                if (AgentWsService.status === "") return "Agent IA";
                return AgentWsService.status === "running" ? "Agent IA : conteneur actif" : "Agent IA : conteneur arrêté";
            }
            font.pixelSize: 12
            color: Theme.textSecondary
        }

        ConfirmMenu {
            Layout.fillWidth: true
            popup: root
            entries: AgentWsService.status === "stopped" ? [root.openEntry] : [root.openEntry, root.closeEntry]
        }
    }
}
