import QtQuick
import "../theme"

Text {
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
    color: Theme.textPrimary
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font.features: { "tnum": 1 }
}
