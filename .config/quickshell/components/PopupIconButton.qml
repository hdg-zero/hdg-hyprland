import QtQuick
import QtQuick.Controls
import "../theme"

// Bouton d'icône des popups et du panneau ; `tile` donne la grande tuile des réglages rapides.
Button {
    id: root

    property string glyph: ""
    property string description: ""
    property bool selected: false
    property bool tile: false
    property bool destructive: false
    property int glyphSize: tile ? 24 : 17

    signal rightClicked()

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: root.rightClicked()
    }

    implicitWidth: 32
    implicitHeight: tile ? 64 : 32
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: description

    contentItem: Text {
        textFormat: Text.PlainText
        text: root.glyph
        font.family: Theme.iconFontFamily
        font.pixelSize: root.glyphSize
        color: !root.enabled ? Theme.textDisabled
            : root.destructive ? Theme.danger
            : root.selected ? Theme.accent : Theme.textSecondary
        opacity: root.enabled ? 1 : 0.4
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // Tuile : élément secondaire (fill-subtle + trait), état actif en lentille.
    // Bouton simple : capsule transparente, survol `hover`.
    background: Item {
        Rectangle {
            anchors.fill: parent
            radius: root.tile ? Theme.radiusMedium : height / 2
            color: root.down || root.hovered ? Theme.hover
                : root.tile ? Theme.fillSubtle : "transparent"
            border.width: root.tile || root.visualFocus ? 1 : 0
            border.color: root.visualFocus ? Theme.accent : Theme.fillSubtleEdge
            Behavior on color { ColorAnimation { duration: Theme.animDurationFast } }
        }
        SelectionLens {
            anchors.fill: parent
            radius: root.tile ? Theme.radiusMedium : height / 2
            shown: root.selected
            tint: root.destructive ? Theme.danger : Theme.accent
        }
    }
}
