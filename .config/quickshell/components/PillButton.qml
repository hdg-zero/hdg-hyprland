import QtQuick
import QtQuick.Layouts
import "../theme"
import "WheelSteps.js" as WheelSteps

Rectangle {
    id: root

    property string icon: ""
    property string text: ""
    property string labelFontFamily: Theme.fontFamily
    property int labelPixelSize: Theme.fontSizeSmall
    property int iconPixelSize: Theme.fontSizeMedium
    property color hoverIconColor: Theme.accent
    property color idleBorderColor: "transparent"
    property color hoverBorderColor: "transparent"
    property color iconColor: active ? Theme.accent : Theme.textSecondary
    property color textColor: active ? Theme.textPrimary : Theme.textSecondary
    property color baseColor: "transparent"
    property color hoverColor: Theme.hover
    property color activeColor: Theme.active
    property bool active: false
    property real customRadius: Theme.radiusPill
    property int customPaddingH: Theme.spacingSm
    property int customPaddingV: 1
    
    property var parentWindow: null
    property real widthPercent: 0
    property real customWidth: 0

    readonly property bool isHovered: mouseArea.containsMouse

    readonly property real effectiveWidth: {
        if (widthPercent > 0) {
            const screenW = (parentWindow && parentWindow.width > 0) 
                ? parentWindow.width 
                : ((parentWindow && parentWindow.screen && parentWindow.screen.width > 0) 
                    ? parentWindow.screen.width 
                    : (Screen.width > 0 ? Screen.width : 1920));
            return Math.round(screenW * widthPercent);
        }
        if (customWidth > 0) return customWidth;
        return layout.implicitWidth + (customPaddingH * 2);
    }

    readonly property var wheelState: ({ sum: 0, time: 0 })

    signal clicked()
    signal rightClicked()
    signal middleClicked()
    /** Molette : nombre de crans signé, positif vers le haut. */
    signal scrolled(int steps)
    signal entered()
    signal exited()

    implicitWidth: effectiveWidth
    implicitHeight: layout.implicitHeight + (customPaddingV * 2)

    radius: customRadius
    color: mouseArea.pressed ? activeColor : (mouseArea.containsMouse ? hoverColor : baseColor)
    border.color: mouseArea.containsMouse ? hoverBorderColor : idleBorderColor
    border.width: border.color.a > 0 ? 1 : 0

    Behavior on color {
        ColorAnimation { duration: Theme.animDurationFast; easing.type: Theme.easingType }
    }
    Behavior on border.color {
        ColorAnimation { duration: Theme.animDurationFast; easing.type: Theme.easingType }
    }

    RowLayout {
        id: layout
        anchors.centerIn: parent
        width: (root.widthPercent > 0 || root.customWidth > 0) ? Math.max(0, root.effectiveWidth - (root.customPaddingH * 2)) : implicitWidth
        spacing: Theme.spacingXs

        Text {
            visible: root.icon !== ""
            textFormat: Text.PlainText
            text: root.icon
            font.family: Theme.iconFontFamily
            font.pixelSize: root.iconPixelSize
            color: mouseArea.containsMouse ? root.hoverIconColor : root.iconColor
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter

            Behavior on color {
                ColorAnimation { duration: Theme.animDurationFast; easing.type: Theme.easingType }
            }
        }

        Text {
            visible: root.text !== ""
            textFormat: Text.PlainText
            text: root.text
            font.family: root.labelFontFamily
            font.pixelSize: root.labelPixelSize
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
            color: mouseArea.containsMouse ? Theme.textPrimary : root.textColor
            verticalAlignment: Text.AlignVCenter
            Layout.fillWidth: root.widthPercent > 0 || root.customWidth > 0
            elide: Text.ElideRight

            Behavior on color {
                ColorAnimation { duration: Theme.animDurationFast; easing.type: Theme.easingType }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onEntered: {
            root.entered();
        }

        onExited: {
            root.exited();
        }

        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                root.clicked();
            } else if (mouse.button === Qt.RightButton) {
                root.rightClicked();
            } else if (mouse.button === Qt.MiddleButton) {
                root.middleClicked();
            }
        }

        onWheel: function(wheel) {
            const steps = WheelSteps.consume(root.wheelState, wheel.angleDelta.y, Date.now());
            if (steps !== 0) root.scrolled(steps);
        }
    }
}
