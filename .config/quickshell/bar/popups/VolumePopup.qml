pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../theme"
import "../../components"
import "../../services"

// Popup de contrôle audio : curseur de volume (0-150 %) et basculement direct
// entre les sorties PipeWire détectées (zéro fork externe).
ModulePopup {
    id: root

    cardWidth: 320
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    readonly property bool isMuted: AudioService.muted
    readonly property int volumePercent: AudioService.volumePercent

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingXs

            PopupText {
                Layout.fillWidth: true
                text: "Audio"
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            PopupIconButton {
                glyph: root.isMuted ? "󰝟" : "󰕾"
                description: root.isMuted ? "Réactiver le son" : "Couper le son"
                selected: root.isMuted
                destructive: root.isMuted
                enabled: AudioService.available
                onClicked: AudioService.toggleMute()
            }

            PopupIconButton {
                glyph: "󰒓"
                description: "Ouvrir pavucontrol"
                onClicked: {
                    AudioService.openMixer();
                    root.close();
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            GlassSlider {
                Layout.fillWidth: true
                from: 0
                to: AudioService.maxPercent
                stepSize: 1
                value: root.volumePercent
                enabled: AudioService.available
                implicitHeight: 28
                leftPadding: 4
                rightPadding: 4
                fillColor: root.isMuted ? Theme.danger : (value > 100 ? Theme.warning : Theme.accent)
                Accessible.name: "Volume de sortie"
                onMoved: AudioService.setVolumePercent(value)
            }

            PopupText {
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
                text: root.isMuted ? "Muet" : (root.volumePercent + " %")
                font.pixelSize: 11
                color: root.isMuted ? Theme.danger : (root.volumePercent > 100 ? Theme.warning : Theme.textSecondary)
            }
        }

        PopupText {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingXs
            text: "SORTIES"
            font.pixelSize: Theme.fontSizeEyebrow
            font.weight: Font.DemiBold
            font.letterSpacing: 0.6
            color: Theme.textDisabled
        }

        PopupText {
            visible: AudioService.sinks.length === 0
            text: "Aucune sortie audio détectée"
            font.pixelSize: 12
            color: Theme.textDisabled
        }

        Repeater {
            model: ScriptModel { values: AudioService.sinks }

            delegate: Button {
                id: sinkRow
                required property var modelData
                readonly property bool isActive: modelData === AudioService.sink

                Layout.fillWidth: true
                implicitHeight: 32
                padding: 7
                hoverEnabled: true
                Accessible.name: AudioService.sinkLabel(modelData)

                onClicked: AudioService.selectSink(sinkRow.modelData)

                background: Item {
                    SelectionLens {
                        anchors.fill: parent
                        shown: sinkRow.isActive || sinkRow.hovered || sinkRow.visualFocus
                        tint: Theme.accent
                    }
                }

                contentItem: RowLayout {
                    spacing: Theme.spacingSm

                    PopupGlyph {
                        text: AudioService.sinkGlyph(sinkRow.modelData)
                        font.pixelSize: 15
                        color: sinkRow.isActive ? Theme.accent : Theme.textSecondary
                    }

                    PopupText {
                        Layout.fillWidth: true
                        text: AudioService.sinkLabel(sinkRow.modelData)
                        font.pixelSize: 12
                        font.weight: sinkRow.isActive ? Font.Medium : Font.Normal
                        color: sinkRow.isActive ? Theme.textPrimary : Theme.textSecondary
                    }

                    PopupGlyph {
                        visible: sinkRow.isActive
                        text: "󰄬"
                        font.pixelSize: 14
                        color: Theme.accent
                    }
                }
            }
        }
    }
}
