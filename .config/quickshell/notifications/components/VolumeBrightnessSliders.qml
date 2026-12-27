import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../../bar"
import "../../components"
import "../../services"

Rectangle {
    id: root

    implicitHeight: 84
    radius: Theme.radiusMedium
    color: Theme.fillSubtle
    border.width: 1
    border.color: Theme.fillSubtleEdge

    component PanelSlider: GlassSlider {
        to: 100
        stepSize: 1
        implicitHeight: 34
        leftPadding: 6
        rightPadding: 6
        focusPolicy: Qt.StrongFocus
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacingMd
        anchors.rightMargin: Theme.spacingMd
        anchors.topMargin: Theme.spacingSm
        anchors.bottomMargin: Theme.spacingSm
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm
            Text {
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSizeLarge
                color: AudioService.muted ? Theme.danger : Theme.textSecondary
                textFormat: Text.PlainText
                text: AudioService.muted ? "󰝟" : "󰕾"
            }
            PanelSlider {
                Layout.fillWidth: true
                value: AudioService.volumePercent
                Accessible.name: "Volume"
                onMoved: AudioService.setVolumePercent(value)
            }
            Text {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMicro
                color: Theme.textSecondary
                textFormat: Text.PlainText
                text: AudioService.volumePercent + " %"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm
            Text {
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSizeLarge
                color: Theme.textSecondary
                text: "󰃠"
            }
            PanelSlider {
                Layout.fillWidth: true
                from: 5
                value: BacklightService.percent
                Accessible.name: "Luminosité"
                onMoved: BacklightService.setPercent(value)
            }
            Text {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMicro
                color: Theme.textSecondary
                textFormat: Text.PlainText
                text: BacklightService.percent + " %"
            }
        }
    }
}
