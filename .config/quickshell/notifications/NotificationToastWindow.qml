pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../components"
import "components"

PanelWindow {
    id: root
    required property var targetScreen
    screen: targetScreen
    anchors { top: true; right: true }
    readonly property var popup: PopupState.currentPopup
    readonly property real baseTop: Theme.relHeight(Theme.barHeightRatio, screen) + 8
    readonly property bool overlapsPopup: popup && popup.visible && popup.barWindow
        && popup.barWindow.screen === root.screen
        && popup.popupX + popup.implicitWidth > root.screen.width - implicitWidth - 12
    // Les toasts restent dans leur coin. Ils ne descendent sous une popup de la barre que si elle
    // était déjà ouverte à leur arrivée ou si un clic l'épingle (LazyPopup bloque le survol à cet
    // endroit). Ils ne remontent pas ensuite, et une popup trop haute pour leur laisser la place ne
    // les déplace pas.
    readonly property real belowPopup: overlapsPopup ? popup.popupY + popup.implicitHeight + 8 : 0
    readonly property bool popupPinned: overlapsPopup && popup.pinned
    property real shiftedTop: 0
    function avoidPopup() {
        if (belowPopup + 160 <= screen.height) shiftedTop = Math.max(shiftedTop, belowPopup);
    }
    onBelowPopupChanged: { if (popupPinned) avoidPopup(); }
    onPopupPinnedChanged: { if (popupPinned) avoidPopup(); }
    Component.onCompleted: {
        PopupState.toastWindow = root;
        avoidPopup();
    }
    Component.onDestruction: PopupState.unregisterToasts(root)
    margins.right: 12
    margins.top: Math.max(baseTop, shiftedTop)
    implicitWidth: Math.max(1, Math.min(380, screen ? screen.width - 24 : 380))
    implicitHeight: Math.max(1, Math.min(toastColumn.implicitHeight,
        (screen ? screen.height : 1080) - margins.top - 12))
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    // Namespace qs-* : la règle de flou Hyprland « quickshell-blur » s'applique aux toasts.
    WlrLayershell.namespace: "qs-toast"
    visible: NotificationService.activeToasts.length > 0

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: toastColumn.implicitHeight
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        Column {
            id: toastColumn
            width: parent.width
            spacing: 8
            Repeater {
                // Les cartes déjà affichées sont conservées quand un toast arrive ou part.
                model: ScriptModel {
                    values: NotificationService.activeToasts
                    objectProp: "id"
                }
                delegate: ToastCard {
                    required property var modelData
                    toast: modelData
                    width: toastColumn.width
                }
            }
        }
    }
}
