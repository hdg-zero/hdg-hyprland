import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications as Notifs
import "../../theme"
import "../../components"
import ".."
import "../NotificationGroups.js" as Groups

Rectangle {
    id: root
    required property var toast
    readonly property var notif: toast ? toast.notification : null
    readonly property var lifetime: toast ? toast.lifetime : null
    readonly property bool critical: notif && notif.urgency === Notifs.NotificationUrgency.Critical
    property double now: Date.now()
    property bool entered: false
    readonly property var actions: notif && notif.actions ? notif.actions : []
    implicitHeight: content.implicitHeight + 28
    // Toast en verre ; un toast critique prend la teinte danger-glass.
    radius: Theme.radiusToast
    color: critical ? Theme.dangerGlass : Theme.glass
    clip: true
    opacity: entered && !(lifetime && lifetime.finishing) ? 1 : 0
    scale: entered ? 1 : 0.97
    transformOrigin: Item.TopRight
    Behavior on opacity { NumberAnimation { duration: Theme.animDurationSlow; easing.type: Theme.easingType } }
    Behavior on scale { NumberAnimation { duration: Theme.animDurationSlow; easing.type: Theme.openEasingType; easing.overshoot: Theme.openOvershoot } }
    Component.onCompleted: entered = true
    HoverHandler {
        id: hover
        onHoveredChanged: { if (root.lifetime && !root.lifetime.stopped) root.lifetime.paused = hovered; }
    }
    Component.onDestruction: { if (lifetime && !lifetime.stopped) lifetime.paused = false; }
    Timer { interval: 60000; running: root.visible; repeat: true; onTriggered: root.now = Date.now() }
    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: 14
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            IconImage {
                id: appIcon
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                asynchronous: true
                source: !root.notif ? "" : root.notif.appIcon
                    ? Quickshell.iconPath(root.notif.appIcon, true) || root.notif.appIcon : root.notif.image || ""
                visible: source.toString() !== "" && status === Image.Ready
            }
            PopupGlyph { visible: !appIcon.visible; text: "󰂚"; font.pixelSize: 16; color: root.critical ? Theme.danger : Theme.accent }
            PopupText { Layout.fillWidth: true; text: root.notif ? root.notif.appName || "Notification" : "Notification"; font.pixelSize: 11; font.weight: Font.Medium; color: root.critical ? Theme.danger : Theme.textDisabled }
            PopupText { text: root.toast ? Groups.relativeTime(root.toast.createdAt, root.now) : ""; font.pixelSize: 10; color: Theme.textDisabled }
            PopupIconButton { implicitWidth: 24; implicitHeight: 24; glyph: "󰅖"; description: "Masquer la notification"; onClicked: NotificationService.dismissToast(root.toast.id) }
        }
        PopupText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.notif ? root.notif.summary || "" : ""
            font.pixelSize: 14
            font.weight: Font.DemiBold
            font.letterSpacing: -0.1
            wrapMode: Text.Wrap
            maximumLineCount: 2
        }
        PopupText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.notif ? Groups.plainText(root.notif.body) : ""
            textFormat: Text.PlainText
            font.pixelSize: 12
            color: Theme.textSecondary
            wrapMode: Text.Wrap
            maximumLineCount: 3
        }
        Flow {
            Layout.fillWidth: true
            visible: root.actions.length > 0
            spacing: 6
            Repeater {
                model: root.actions
                delegate: Button {
                    id: actionButton
                    required property var modelData
                    width: Math.min(implicitWidth, parent.width)
                    implicitHeight: 28
                    leftPadding: 10
                    rightPadding: 10
                    focusPolicy: Qt.StrongFocus
                    Accessible.name: modelData.text || "Action"
                    contentItem: PopupText { text: actionButton.modelData.text || "Action"; font.pixelSize: 12; font.weight: Font.Medium; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: Theme.textPrimary }
                    // Action en capsule : élément secondaire (fill-subtle + trait).
                    background: Rectangle { radius: height / 2; color: actionButton.hovered ? Theme.hover : Theme.fillSubtle; border.width: 1; border.color: actionButton.visualFocus ? Theme.accent : Theme.fillSubtleEdge }
                    onClicked: { if (modelData && typeof modelData.invoke === "function") modelData.invoke(); }
                }
            }
        }
    }
    // Jauge de durée de 2 px, sous le contenu. Animée à la cadence de l'écran, elle repart du temps
    // restant tenu par le service et s'arrête avec lui.
    Rectangle {
        id: gauge
        property real progress: 0
        function sync() {
            drain.stop();
            if (!root.lifetime || root.lifetime.durationMs <= 0) return;
            const left = root.lifetime.timeLeft();
            progress = left / root.lifetime.durationMs;
            if (!root.lifetime.counting) return;
            drain.duration = Math.max(1, Math.round(left));
            drain.start();
        }
        Component.onCompleted: sync()
        Connections {
            target: root.lifetime
            function onCountdownChanged() { gauge.sync(); }
        }
        NumberAnimation { id: drain; target: gauge; property: "progress"; to: 0 }
        visible: root.lifetime && root.lifetime.durationMs > 0
        height: 2
        radius: 1
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        x: 16
        width: Math.max(0, parent.width - 32)
        color: Theme.rim
        Rectangle {
            height: parent.height
            radius: 1
            width: parent.width * gauge.progress
            color: root.critical ? Theme.danger : Theme.accent
        }
    }

    Rectangle {
        visible: !Theme.matte
        x: root.radius; y: 1
        width: Math.max(0, root.width - root.radius * 2); height: 1
        color: Theme.sheen
    }
    GlassRim { anchors.fill: parent; radius: root.radius }
}
