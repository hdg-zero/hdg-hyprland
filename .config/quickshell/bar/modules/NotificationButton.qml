import QtQuick
import "../../theme"
import "../components"
import "../../notifications"

BarPillButton {
    id: root
    description: "Notifications · clic droit : Ne pas déranger"

    active: NotificationService.dnd
    icon: NotificationService.dnd ? "󰂛" : (NotificationService.unreadCount > 0 ? "󱅫" : "󰂚")
    iconColor: NotificationService.dnd ? Theme.warning : (NotificationService.unreadCount > 0 ? Theme.accent : Theme.textSecondary)
    text: NotificationService.unreadCount > 0 ? NotificationService.unreadCount.toString() : ""
    customPaddingH: Theme.spacingSm
    customPaddingV: 1

    onClicked: {
        NotificationService.togglePanel();
    }

    onRightClicked: {
        NotificationService.toggleDnd();
    }
}
