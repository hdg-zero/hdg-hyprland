import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import "../theme"

PopupWindow {
    id: root

    property var barWindow: null
    property var anchorItem: null
    property bool isOpen: false
    property bool pinned: false
    property real cardWidth: 260
    property real cardHeight: 0
    property real contentHeight: cardHeight
    property int contentPadding: Theme.popupPadding
    property bool keepAspectRatio: false
    property real popupX: 0
    property real popupY: 0
    property bool closedNotified: false
    default property alias content: innerContainer.data
    signal fullyClosed()

    readonly property bool isHovered: (anchorItem && anchorItem.isHovered) || cardHover.hovered
    readonly property real availableWidth: Math.max(1,
        (barWindow && barWindow.screen ? barWindow.screen.width : 1920) - 24)
    readonly property real maximumHeight: Math.max(1,
        (barWindow && barWindow.screen ? barWindow.screen.height : 1080)
        - Theme.relHeight(Theme.barHeightRatio, barWindow ? barWindow.screen : null) - 32)
    readonly property real geometryScale: keepAspectRatio
        ? Math.min(1, availableWidth / Math.max(1, cardWidth), maximumHeight / Math.max(1, cardHeight)) : 1
    readonly property int effectiveWidth: Math.max(1, Math.floor(keepAspectRatio
        ? cardWidth * geometryScale : Math.min(cardWidth, availableWidth)))

    anchor.window: barWindow
    anchor.rect: Qt.rect(popupX, popupY, 1, 1)
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.ResizeY
    color: "transparent"
    visible: isOpen || card.opacity > 0
    implicitWidth: effectiveWidth
    implicitHeight: keepAspectRatio ? Math.max(1, Math.floor(cardHeight * geometryScale))
        : Math.min(Math.ceil(cardHeight), maximumHeight)

    function updatePlacement() {
        if (!anchorItem || !barWindow) return;
        var point = anchorItem.mapToItem(barWindow.contentItem, anchorItem.width / 2, anchorItem.height);
        popupX = Math.max(12, Math.min(barWindow.width - effectiveWidth - 12, point.x - effectiveWidth / 2));
        popupY = point.y + Theme.spacingSm;
    }
    function open() {
        closedNotified = false;
        isOpen = true;
        updatePlacement();
        PopupState.registerPopup(root);
        Qt.callLater(syncFocus);
    }
    function close() {
        isOpen = false;
        focusGrab.active = false;
        if (card.opacity <= 0 && !opacityAnimation.running) Qt.callLater(finishClose);
    }
    function toggle() { if (isOpen) close(); else open(); }
    function syncFocus() { focusGrab.active = isOpen && pinned; }
    function finishClose() {
        if (isOpen || closedNotified || card.opacity > 0) return;
        closedNotified = true;
        PopupState.unregisterPopup(root);
        fullyClosed();
    }
    onPinnedChanged: Qt.callLater(syncFocus)
    Component.onDestruction: PopupState.unregisterPopup(root)

    Connections {
        target: root.anchor // qmllint disable incompatible-type
        function onAnchoring() { root.updatePlacement(); }
    }

    HyprlandFocusGrab {
        id: focusGrab
        windows: root.barWindow ? [root, root.barWindow] : [root]
        onCleared: { if (root.isOpen && root.pinned) root.close(); }
    }
    Shortcut { sequence: "Escape"; enabled: root.isOpen && root.pinned; onActivated: root.close() }

    Rectangle {
        id: card
        anchors.fill: parent
        // Plaque de verre : teinte glass sur le flou Hyprland (règle blur_popups de qs-bar).
        radius: Theme.radiusLarge
        color: Theme.glass
        opacity: root.isOpen ? 1 : 0
        scale: root.isOpen ? 1 : 0.96
        transformOrigin: Item.Top
        clip: true
        // Ouverture 240 ms avec léger rebond, fermeture 140 ms sans rebond.
        Behavior on opacity {
            NumberAnimation {
                id: opacityAnimation
                duration: root.isOpen ? Theme.animDurationSlow : Theme.animDurationFast
                easing.type: Theme.easingType
                onRunningChanged: { if (!running) root.finishClose(); }
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: root.isOpen ? Theme.animDurationSlow : Theme.animDurationFast
                easing.type: root.isOpen ? Theme.openEasingType : Theme.easingType
                easing.overshoot: Theme.openOvershoot
            }
        }
        HoverHandler { id: cardHover }
        Flickable {
            id: scroller
            anchors.fill: parent
            anchors.margins: root.contentPadding
            contentWidth: width
            contentHeight: innerContainer.height
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            Item {
                id: innerContainer
                width: scroller.width
                height: Math.max(0, root.contentHeight - root.contentPadding * 2)
            }
        }
        // Lumière interne et contour spéculaire, au-dessus du contenu.
        Rectangle {
            visible: !Theme.matte
            x: card.radius; y: 1
            width: Math.max(0, card.width - card.radius * 2); height: 1
            color: Theme.sheen
        }
        GlassRim { anchors.fill: parent; radius: card.radius }
    }
}
