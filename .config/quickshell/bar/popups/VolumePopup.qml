pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import "../../theme"
import "../../components"

// Popup de contrôle audio : curseur de volume (0-150 %) et basculement direct
// entre les sorties PipeWire détectées (zéro fork externe).
ModulePopup {
    id: root

    cardWidth: 320
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    readonly property var sinks: {
        var raw = (Pipewire.nodes && Pipewire.nodes.values) ? Pipewire.nodes.values : [];
        var list = [];
        for (let i = 0; i < raw.length; i++) {
            const node = raw[i];
            if (node && node.audio && node.isSink && !node.isStream) {
                list.push(node);
            }
        }
        list.sort(function(a, b) {
            return root.sinkLabel(a).toLowerCase().localeCompare(root.sinkLabel(b).toLowerCase());
        });
        return list;
    }

    PwObjectTracker {
        objects: [
            Pipewire.defaultAudioSink,
            Pipewire.preferredDefaultAudioSink
        ].concat(root.sinks)
    }

    readonly property var activeSink: Pipewire.defaultAudioSink ?? Pipewire.preferredDefaultAudioSink
    readonly property var activeAudio: activeSink ? activeSink.audio : null
    readonly property bool isMuted: !!(activeAudio && activeAudio.muted)
    readonly property int volumePercent: (activeAudio && activeAudio.volume !== undefined)
        ? Math.max(0, Math.round(activeAudio.volume * 100))
        : 0

    function sinkLabel(node) {
        if (!node) return "Sortie audio";
        return node.nickname || node.description || node.name || "Sortie audio";
    }

    function isActiveSink(node) {
        if (!node || !root.activeSink) return false;
        return root.activeSink === node || (node.id !== undefined && root.activeSink.id === node.id);
    }

    function sinkGlyph(node) {
        if (!node) return "󰕾";
        var name = (node.name || "").toLowerCase();
        var desc = (node.description || "").toLowerCase();
        var nick = (node.nickname || "").toLowerCase();
        var bus = (node.properties && node.properties["device.bus"]) ? node.properties["device.bus"].toLowerCase() : "";
        var api = (node.properties && node.properties["device.api"]) ? node.properties["device.api"].toLowerCase() : "";
        if (bus === "bluetooth" || api === "bluez5" || name.indexOf("bluez") !== -1 || desc.indexOf("bluetooth") !== -1) {
            return "󰂯";
        }
        if (desc.indexOf("headphone") !== -1 || desc.indexOf("headset") !== -1 || nick.indexOf("casque") !== -1) {
            return "󰋋";
        }
        if (name.indexOf("hdmi") !== -1 || desc.indexOf("hdmi") !== -1 || desc.indexOf("displayport") !== -1) {
            return "󰍹";
        }
        return "󰕾";
    }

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
                enabled: root.activeAudio !== null
                onClicked: {
                    if (root.activeAudio && root.activeAudio.muted !== undefined) {
                        root.activeAudio.muted = !root.activeAudio.muted;
                    }
                }
            }

            PopupIconButton {
                glyph: "󰒓"
                description: "Ouvrir pavucontrol"
                onClicked: {
                    Quickshell.execDetached(["uwsm", "app", "--", "pavucontrol", "-t", "3"]);
                    root.close();
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            Slider {
                id: volSlider
                Layout.fillWidth: true
                from: 0
                to: 150
                stepSize: 1
                value: root.volumePercent
                enabled: root.activeAudio !== null
                implicitHeight: 28
                leftPadding: 4
                rightPadding: 4
                Accessible.name: "Volume de sortie"

                onMoved: {
                    if (root.activeAudio && root.activeAudio.volume !== undefined) {
                        root.activeAudio.volume = value / 100.0;
                    }
                }

                background: Rectangle {
                    x: volSlider.leftPadding
                    y: volSlider.topPadding + volSlider.availableHeight / 2 - height / 2
                    width: volSlider.availableWidth
                    height: 5
                    radius: 3
                    color: Theme.rim

                    Rectangle {
                        width: volSlider.visualPosition * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: root.isMuted ? Theme.danger : (volSlider.value > 100 ? Theme.warning : Theme.accent)
                    }
                }

                handle: Rectangle {
                    x: volSlider.leftPadding + volSlider.visualPosition * (volSlider.availableWidth - width)
                    y: volSlider.topPadding + volSlider.availableHeight / 2 - height / 2
                    width: 12
                    height: 12
                    radius: 6
                    color: Theme.text
                    border.width: volSlider.activeFocus ? 2 : 0
                    border.color: Theme.accent
                }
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
            visible: root.sinks.length === 0
            text: "Aucune sortie audio détectée"
            font.pixelSize: 12
            color: Theme.textDisabled
        }

        Repeater {
            model: root.sinks

            delegate: Button {
                id: sinkRow
                required property var modelData
                readonly property bool isActive: root.isActiveSink(modelData)

                Layout.fillWidth: true
                implicitHeight: 32
                padding: 7
                hoverEnabled: true
                Accessible.name: root.sinkLabel(modelData)

                onClicked: {
                    Pipewire.preferredDefaultAudioSink = sinkRow.modelData;
                }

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
                        text: root.sinkGlyph(sinkRow.modelData)
                        font.pixelSize: 15
                        color: sinkRow.isActive ? Theme.accent : Theme.textSecondary
                    }

                    PopupText {
                        Layout.fillWidth: true
                        text: root.sinkLabel(sinkRow.modelData)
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
