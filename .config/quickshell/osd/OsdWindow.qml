import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../components"

// Pastille OSD flottante Verre noir affichée brièvement lors des changements de
// volume, coupure micro ou luminosité (particulièrement utile en plein écran).
PanelWindow {
    id: root

    required property var targetScreen
    screen: targetScreen

    anchors {
        bottom: true
    }

    margins.bottom: 64
    implicitWidth: 256
    implicitHeight: 54
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-osd"

    visible: OsdService.visible || card.opacity > 0.01

    readonly property color stateAccent: OsdService.muted
        ? Theme.danger
        : (OsdService.overdrive ? Theme.warning : Theme.accent)

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusLarge
        color: OsdService.muted ? Theme.dangerGlass : Theme.glass
        clip: true

        opacity: OsdService.visible ? 1.0 : 0.0
        scale: OsdService.visible ? 1.0 : 0.96
        transformOrigin: Item.Bottom

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animDurationFast
                easing.type: Theme.easingType
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animDurationFast
                easing.type: Theme.easingType
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacingMd
            anchors.rightMargin: Theme.spacingMd
            spacing: Theme.spacingMd

            Text {
                textFormat: Text.PlainText
                text: OsdService.glyph
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSizeLarge
                color: root.stateAccent
                verticalAlignment: Text.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: OsdService.hasBar ? 5 : 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXs

                    Text {
                        Layout.fillWidth: true
                        text: OsdService.label
                        textFormat: Text.PlainText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeTiny
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: OsdService.hasBar
                        text: OsdService.muted ? "Muet" : (OsdService.value + " %")
                        textFormat: Text.PlainText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeTiny
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                        color: root.stateAccent
                    }
                }

                Rectangle {
                    visible: OsdService.hasBar
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Theme.rim

                    Rectangle {
                        height: parent.height
                        radius: parent.radius
                        width: parent.width * Math.max(0, Math.min(1, OsdService.value / Math.max(1, OsdService.maxValue)))
                        color: root.stateAccent

                        Behavior on width {
                            NumberAnimation {
                                duration: 90
                                easing.type: Theme.easingType
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: !Theme.matte
            x: card.radius
            y: 1
            width: Math.max(0, card.width - card.radius * 2)
            height: 1
            color: Theme.sheen
        }
        GlassRim {
            anchors.fill: parent
            radius: card.radius
        }
    }
}
