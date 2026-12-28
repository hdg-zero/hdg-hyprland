import QtQuick
import "../../theme"
import "../../components"
import "../../session"

// Menu d'énergie avec confirmation en 2 clics pour toutes les actions destructives
// (Déconnexion, Redémarrer, Éteindre).
ModulePopup {
    id: root

    cardWidth: 220
    cardHeight: menu.implicitHeight + Theme.popupPadding * 2

    ConfirmMenu {
        id: menu
        popup: root
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        entries: [
            { label: "Verrouiller", glyph: "󰌾", confirm: false, destructive: false, action: function() { SessionService.lock(); } },
            { label: "Veille", glyph: "󰤄", confirm: false, destructive: false, action: function() { SessionService.suspend(); } },
            { label: "Déconnexion", glyph: "󰍃", confirm: true, destructive: true, action: function() { SessionService.logout(); } },
            { label: "Redémarrer", glyph: "󰜉", confirm: true, destructive: true, action: function() { SessionService.reboot(); } },
            { label: "Éteindre", glyph: "⏻", confirm: true, destructive: true, action: function() { SessionService.shutdown(); } }
        ]
    }
}
