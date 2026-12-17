import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../components"
import "../session"
import "./components"

PanelWindow {
    id: root

    property var modelData: null
    property var targetScreen: null
    screen: targetScreen || modelData

    // Détection de l'écran actuellement actif pour le routage exclusif du focus clavier.
    // Doc officielle Quickshell v0.3.1 (https://quickshell.org/docs/v0.3.1/types/Quickshell.Hyprland/Hyprland/) :
    // Hyprland.focusedMonitor renvoie le moniteur ciblé, monitorFor(screen) résout l'écran Quickshell.
    readonly property bool isCurrentMonitor: {
        if (!root.screen) return true;
        var focused = Hyprland.focusedMonitor;
        var current = Hyprland.monitorFor(root.screen);
        return (focused && current) ? (focused.id === current.id) : true;
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    // Doc officielle Quickshell v0.3.1 (https://quickshell.org/docs/v0.3.1/types/Quickshell.Wayland/WlrKeyboardFocus/) :
    // WlrKeyboardFocus.Exclusive capture immédiatement les entrées clavier dès l'ouverture du panneau,
    // évitant de devoir cliquer manuellement sur le panneau pour saisir du texte.
    WlrLayershell.keyboardFocus: (visible && isCurrentMonitor) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-panel"

    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        onActivated: {
            NotificationService.panelVisible = false;
        }
    }

    property bool initialized: false
    // Sélecteurs de fond d'écran et de profils d'écran, repliés par défaut.
    property bool themeExpanded: false
    property bool displayExpanded: false
    property bool shutdownArmed: false
    visible: NotificationService.panelVisible

    Timer {
        id: shutdownArmTimer
        interval: 3000
        repeat: false
        onTriggered: root.shutdownArmed = false
    }

    function refreshStatus() {
        sliders.refresh();
    }

    onVisibleChanged: {
        if (!initialized) return;
        if (visible) {
            refreshStatus();
            scratchpad.loadNotes();
            Qt.callLater(scratchpad.focusEditor);
        } else {
            root.shutdownArmed = false;
            shutdownArmTimer.stop();
            NotificationService.flushNotes();
        }
    }

    // Lazy loading : à la recréation par le Loader, la fenêtre naît déjà visible —
    // onVisibleChanged(false→true) ne part pas toujours. On rafraîchit donc aussi à la fin
    // de l'instanciation (états Wi-Fi/BT/micro, curseurs, notes et focus immédiat du scratchpad).
    Component.onCompleted: {
        initialized = true;
        if (visible) {
            refreshStatus();
            scratchpad.loadNotes();
            Qt.callLater(scratchpad.focusEditor);
        }
    }

    // Rafraîchissement initial à l'ouverture : l'état audio/volume étant désormais réactif
    // en direct via Quickshell.Services.Pipewire, tout polling périodique est éliminé.

    // Voile dismissible au clic. Son opacité reste sous le seuil ignore_alpha de la règle
    // de flou Hyprland : seul le panneau est flouté, pas tout l'écran.
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Theme.scrim

        MouseArea {
            anchors.fill: parent
            onClicked: {
                NotificationService.panelVisible = false;
            }
        }
    }

    Rectangle {
        id: panelCard
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.round(Theme.relHeight(Theme.barHeightRatio, root.screen) + Theme.spacingSm)
        width: Math.min(Theme.notificationPanelWidth, Math.max(0, parent.width - Theme.spacingLg * 2))
        height: Math.min(panelCol.implicitHeight + Theme.spacingLg * 2,
            Math.max(0, parent.height - anchors.topMargin - Theme.spacingLg))
        radius: Theme.radiusLarge
        color: Theme.glass
        clip: true

        // Ouverture : léger rebond (240 ms).
        opacity: 0
        scale: 0.97
        transformOrigin: Item.Top
        Component.onCompleted: { opacity = 1; scale = 1; }
        Behavior on opacity { NumberAnimation { duration: Theme.animDurationSlow; easing.type: Theme.easingType } }
        Behavior on scale { NumberAnimation { duration: Theme.animDurationSlow; easing.type: Theme.openEasingType; easing.overshoot: Theme.openOvershoot } }

        // Les clics dans les espaces de la carte ne ferment pas le panneau.
        MouseArea { anchors.fill: parent }

        Flickable {
            id: panelScroll
            anchors.fill: parent
            anchors.margins: Theme.spacingLg
            contentWidth: width
            contentHeight: panelCol.implicitHeight
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: panelCol
                width: panelScroll.width
                spacing: Theme.spacingSm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXs

                    PanelIconButton {
                        glyph: "󰌾"
                        description: "Verrouiller"
                        onClicked: {
                            NotificationService.panelVisible = false;
                            SessionService.lock();
                        }
                    }
                    PanelIconButton {
                        glyph: "⏻"
                        description: root.shutdownArmed ? "Cliquer à nouveau pour éteindre" : "Éteindre"
                        selected: root.shutdownArmed
                        destructive: root.shutdownArmed
                        onClicked: {
                            if (!root.shutdownArmed) {
                                root.shutdownArmed = true;
                                shutdownArmTimer.restart();
                                return;
                            }
                            root.shutdownArmed = false;
                            shutdownArmTimer.stop();
                            NotificationService.panelVisible = false;
                            SessionService.shutdown();
                        }
                    }
                    PanelIconButton {
                        glyph: "󰸉"
                        description: "Fond d'écran et thème"
                        selected: root.themeExpanded
                        onClicked: {
                            root.themeExpanded = !root.themeExpanded;
                            if (root.themeExpanded) root.displayExpanded = false;
                        }
                    }
                    PanelIconButton {
                        glyph: "󰍹"
                        description: "Profils d'écran"
                        selected: root.displayExpanded
                        onClicked: {
                            root.displayExpanded = !root.displayExpanded;
                            if (root.displayExpanded) {
                                root.themeExpanded = false;
                                displayPicker.refresh();
                            }
                        }
                    }
                    Item { Layout.fillWidth: true }
                    PanelIconButton {
                        glyph: "󰃢"
                        description: "Effacer les notifications"
                        enabled: NotificationService.unreadCount > 0
                        onClicked: NotificationService.clearAll()
                    }
                    PanelIconButton {
                        glyph: "󰅖"
                        description: "Fermer"
                        onClicked: NotificationService.panelVisible = false
                    }
                }

                WallpaperPicker {
                    Layout.fillWidth: true
                    visible: root.themeExpanded
                }

                DisplayProfilePicker {
                    id: displayPicker
                    Layout.fillWidth: true
                    visible: root.displayExpanded
                }

                // Ne pas déranger : une ligne avec interrupteur (radius-md, fill-subtle).
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: Theme.radiusMedium
                    color: Theme.fillSubtle
                    border.width: 1
                    border.color: Theme.fillSubtleEdge

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingMd
                        anchors.rightMargin: Theme.spacingSm + 2
                        spacing: Theme.spacingSm + 2

                        Text {
                            text: NotificationService.dnd ? "󰂛" : "󰂚"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 16
                            color: NotificationService.dnd ? Theme.accent : Theme.textSecondary
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Ne pas déranger"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                            color: Theme.textPrimary
                        }
                        GlassSwitch {
                            checked: NotificationService.dnd
                            Accessible.name: "Ne pas déranger"
                            onToggled: NotificationService.toggleDnd()
                        }
                    }
                }

                QuickSettings {
                    id: quickSettings
                    targetScreen: root.screen
                    Layout.fillWidth: true
                }

                VolumeBrightnessSliders {
                    id: sliders
                    targetScreen: root.screen
                    Layout.fillWidth: true
                    audioMuted: quickSettings.audioMuted
                }

                NotificationList {
                    id: notifList
                    targetScreen: root.screen
                    Layout.fillWidth: true
                    // Le bloc-notes garde ses 40 % ; l'historique absorbe la variation.
                    maximumHeight: Math.max(80, Math.min(200,
                        Theme.relHeight(0.60, root.screen) - 450))
                }

                Scratchpad {
                    id: scratchpad
                    targetScreen: root.screen
                    Layout.fillWidth: true
                }
            }
        }

        Rectangle {
            visible: !Theme.matte
            x: panelCard.radius; y: 1
            width: Math.max(0, panelCard.width - panelCard.radius * 2); height: 1
            color: Theme.sheen
        }
        GlassRim { anchors.fill: parent; radius: panelCard.radius }
    }
}
