import QtQuick
import "../theme"

Rectangle {
    property real progress: 0
    property color fillColor: PopupStyle.accent
    implicitHeight: 6
    radius: height / 2
    color: Theme.rim
    Rectangle {
        width: parent.width * Math.max(0, Math.min(1, parent.progress))
        height: parent.height
        radius: parent.radius
        color: parent.fillColor
    }
}
