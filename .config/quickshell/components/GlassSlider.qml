import QtQuick
import QtQuick.Controls
import "../theme"

// Curseur commun : volume, luminosité, position de lecture.
Slider {
    id: control

    property color fillColor: Theme.accent
    property real trackHeight: 5
    property real handleSize: 12

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: control.trackHeight
        radius: Math.ceil(height / 2)
        color: Theme.rim

        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: control.fillColor
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.handleSize
        height: width
        radius: width / 2
        color: Theme.textPrimary
        border.width: control.activeFocus ? 2 : 0
        border.color: Theme.accent
    }
}
