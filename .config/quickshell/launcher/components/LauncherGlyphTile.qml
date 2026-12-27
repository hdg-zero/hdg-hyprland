import QtQuick
import "../../theme"

// Tuile d'en-tête des cartes du lanceur.
Rectangle {
    id: root

    property string glyph: ""

    implicitWidth: 36
    implicitHeight: 36
    radius: Theme.radiusSmall
    color: Theme.withAlpha(Theme.accent, 0.15)
    border.color: Theme.accent
    border.width: 1

    Text {
        anchors.centerIn: parent
        font.family: Theme.iconFontFamily
        font.pixelSize: Theme.fontSizeLarge
        color: Theme.accent
        textFormat: Text.PlainText
        text: root.glyph
    }
}
