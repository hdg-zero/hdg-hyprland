import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import "../../theme"
import "../../components"
import "../../components/Formatters.js" as Formatters

// Popup lecteur média MPRIS : changement de source si plusieurs lecteurs sont actifs,
// pochette, barre de progression interactive et commandes de lecture.
ModulePopup {
    id: root

    property var targetPlayer: null
    property int selectedPlayerIndex: -1

    cardWidth: 310
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    readonly property var players: {
        if (!Mpris.players || !Mpris.players.values) return [];
        var raw = Mpris.players.values;
        var out = [];
        for (var i = 0; i < raw.length; i++) {
            if (raw[i]) out.push(raw[i]);
        }
        return out;
    }

    readonly property var player: {
        if (selectedPlayerIndex >= 0 && selectedPlayerIndex < players.length) {
            return players[selectedPlayerIndex];
        }
        if (targetPlayer && players.indexOf(targetPlayer) !== -1) {
            return targetPlayer;
        }
        for (var i = 0; i < players.length; i++) {
            if (players[i].playbackState === MprisPlaybackState.Playing) {
                return players[i];
            }
        }
        for (var j = 0; j < players.length; j++) {
            if (players[j].trackTitle && players[j].trackTitle.length > 0) {
                return players[j];
            }
        }
        return players.length > 0 ? players[0] : null;
    }

    readonly property int currentPlayerIdx: player ? Math.max(0, players.indexOf(player)) : 0
    readonly property bool isPlaying: player ? (player.playbackState === MprisPlaybackState.Playing) : false
    readonly property bool hasProgress: !!(player && player.lengthSupported && player.length > 0)
    readonly property bool canSeek: !!(player && player.canSeek && player.positionSupported)

    function cyclePlayer(delta) {
        if (root.players.length <= 1) return;
        root.selectedPlayerIndex = (root.currentPlayerIdx + delta + root.players.length) % root.players.length;
    }

    onPlayersChanged: {
        if (root.selectedPlayerIndex >= root.players.length) {
            root.selectedPlayerIndex = -1;
        }
    }

    // Quickshell ne notifie pas `position` en continu pour économiser le CPU :
    // on ne sollicite `positionChanged()` que lorsque la popup est ouverte et en lecture.
    Timer {
        interval: 1000
        repeat: true
        running: root.isOpen && root.isPlaying && !!(root.player && root.player.positionSupported)
        onTriggered: {
            if (root.player) root.player.positionChanged();
        }
    }

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingSm

        RowLayout {
            Layout.fillWidth: true
            visible: root.players.length > 1
            spacing: Theme.spacingXs

            PopupIconButton {
                implicitWidth: 24
                implicitHeight: 24
                glyph: "󰅁"
                description: "Lecteur précédent"
                onClicked: root.cyclePlayer(-1)
            }

            PopupText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: (root.player ? (root.player.identity || "Lecteur") : "Lecteur")
                    + " (" + (root.currentPlayerIdx + 1) + "/" + root.players.length + ")"
                font.pixelSize: 11
                color: Theme.textSecondary
            }

            PopupIconButton {
                implicitWidth: 24
                implicitHeight: 24
                glyph: "󰅂"
                description: "Lecteur suivant"
                onClicked: root.cyclePlayer(1)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMd

            Rectangle {
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                radius: Theme.radiusSmall
                color: Theme.fillSubtle
                clip: true

                Image {
                    id: cover
                    anchors.fill: parent
                    asynchronous: true
                    sourceSize.width: 64
                    sourceSize.height: 64
                    source: root.player ? (root.player.trackArtUrl || "") : ""
                    fillMode: Image.PreserveAspectCrop
                }

                PopupGlyph {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    text: "󰝚"
                    font.pixelSize: 25
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXs

                PopupText {
                    Layout.fillWidth: true
                    text: root.player ? (root.player.trackTitle || "Aucune lecture") : "Aucun lecteur"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
                PopupText {
                    Layout.fillWidth: true
                    visible: root.player !== null
                    text: root.player ? (root.player.trackArtist || "") : ""
                    font.pixelSize: 11
                    color: Theme.textSecondary
                }
                PopupText {
                    Layout.fillWidth: true
                    visible: root.player !== null
                    text: root.player ? (root.player.trackAlbum || root.player.identity || "") : ""
                    font.pixelSize: 11
                    color: Theme.textSecondary
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.hasProgress
            spacing: 2

            Slider {
                id: seekSlider
                Layout.fillWidth: true
                from: 0
                to: root.player ? Math.max(1, root.player.length) : 1
                value: root.player ? Math.max(0, Math.min(to, root.player.position)) : 0
                enabled: root.canSeek
                implicitHeight: 20
                leftPadding: 2
                rightPadding: 2
                Accessible.name: "Position de lecture"

                onMoved: {
                    if (root.player && root.canSeek) {
                        root.player.position = value;
                    }
                }

                background: Rectangle {
                    x: seekSlider.leftPadding
                    y: seekSlider.topPadding + seekSlider.availableHeight / 2 - height / 2
                    width: seekSlider.availableWidth
                    height: 4
                    radius: 2
                    color: Theme.rim

                    Rectangle {
                        width: seekSlider.visualPosition * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: Theme.accent
                    }
                }

                handle: Rectangle {
                    x: seekSlider.leftPadding + seekSlider.visualPosition * (seekSlider.availableWidth - width)
                    y: seekSlider.topPadding + seekSlider.availableHeight / 2 - height / 2
                    width: seekSlider.hovered || seekSlider.pressed ? 10 : 0
                    height: width
                    radius: width / 2
                    color: Theme.text
                }
            }

            RowLayout {
                Layout.fillWidth: true

                PopupText {
                    text: Formatters.formatMediaTime(root.player ? root.player.position : 0)
                    font.pixelSize: 10
                    color: Theme.textDisabled
                }
                Item { Layout.fillWidth: true }
                PopupText {
                    text: Formatters.formatMediaTime(root.player ? root.player.length : 0)
                    font.pixelSize: 10
                    color: Theme.textDisabled
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter

            PopupIconButton {
                glyph: "󰒮"
                description: "Précédent"
                enabled: root.player && root.player.canGoPrevious
                onClicked: root.player.previous()
            }
            PopupIconButton {
                implicitWidth: 38
                implicitHeight: 38
                glyph: root.isPlaying ? "󰏤" : "󰐊"
                description: root.isPlaying ? "Mettre en pause" : "Lire"
                selected: true
                enabled: root.player && root.player.canTogglePlaying
                onClicked: root.player.togglePlaying()
            }
            PopupIconButton {
                glyph: "󰒭"
                description: "Suivant"
                enabled: root.player && root.player.canGoNext
                onClicked: root.player.next()
            }
        }
    }
}
