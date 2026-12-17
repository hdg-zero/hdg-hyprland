import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import "../../theme"
import "../"
import "../../caffeine"

ColumnLayout {
    id: root

    property var targetScreen: null
    spacing: Theme.spacingSm

    // Suivi réactif natif PipeWire (zéro polling, synchronisation instantanée avec le système)
    PwObjectTracker {
        objects: [
            Pipewire.defaultAudioSink,
            Pipewire.defaultAudioSource
        ]
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    // États matériels réactifs natifs (zéro fork shell) :
    // - Networking.wifiEnabled pilote le commutateur logiciel rfkill.
    // - Bluetooth.defaultAdapter.enabled pilote l'adaptateur BlueZ via D-Bus.
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: !!(btAdapter && btAdapter.enabled)
    readonly property bool micMuted: (source && source.audio && source.audio.muted !== undefined) ? source.audio.muted : false
    readonly property bool audioMuted: (sink && sink.audio && sink.audio.muted !== undefined) ? sink.audio.muted : false

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingSm

        PanelIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: root.wifiEnabled ? "󰖩" : "󰖪"
            description: "Wi-Fi"
            selected: root.wifiEnabled
            onClicked: {
                Networking.wifiEnabled = !Networking.wifiEnabled;
            }
        }

        PanelIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: root.btEnabled ? "󰂯" : "󰂲"
            description: "Bluetooth"
            selected: root.btEnabled
            enabled: root.btAdapter !== null
            onClicked: {
                if (root.btAdapter) {
                    root.btAdapter.enabled = !root.btAdapter.enabled;
                }
            }
        }

        PanelIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: CaffeineService.active ? "󰅶" : "󰾪"
            description: "Caféine"
            selected: CaffeineService.active
            onClicked: CaffeineService.toggle()
        }

        PanelIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: root.micMuted ? "󰍭" : "󰍬"
            description: root.micMuted ? "Activer le micro" : "Couper le micro"
            selected: !root.micMuted
            destructive: root.micMuted
            onClicked: {
                if (root.source && root.source.audio && root.source.audio.muted !== undefined) {
                    root.source.audio.muted = !root.source.audio.muted;
                } else {
                    Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
                }
            }
        }

        PanelIconButton {
            Layout.fillWidth: true
            tile: true
            glyph: root.audioMuted ? "󰝟" : "󰕾"
            description: root.audioMuted ? "Activer le son" : "Couper le son"
            selected: !root.audioMuted
            destructive: root.audioMuted
            onClicked: {
                if (root.sink && root.sink.audio && root.sink.audio.muted !== undefined) {
                    root.sink.audio.muted = !root.sink.audio.muted;
                } else {
                    Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
                }
            }
        }
    }
}
