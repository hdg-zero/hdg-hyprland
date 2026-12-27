import QtQuick
import QtQuick.Layouts
import "../../theme"

// Rappel de la touche à presser, à droite de l'en-tête d'une carte.
Rectangle {
    id: root

    property string glyph: ""
    property string text: ""

    implicitHeight: 24
    implicitWidth: hintRow.implicitWidth + Theme.spacingSm * 2
    radius: Theme.radiusSmall
    color: Theme.hover
    border.color: Theme.fillSubtleEdge
    border.width: 1

    RowLayout {
        id: hintRow
        anchors.centerIn: parent
        spacing: 4

        Text {
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.accent
            textFormat: Text.PlainText
            text: root.glyph
        }

        Text {
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeTiny
            font.bold: true
            color: Theme.textPrimary
            textFormat: Text.PlainText
            text: root.text
        }
    }
}
