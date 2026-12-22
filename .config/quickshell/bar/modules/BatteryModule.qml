pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../components"
import "../../components"
import "../../services"
import "../popups"

Item {
    id: root

    property var parentWindow: null

    readonly property int percentage: BatteryService.percentage

    visible: BatteryService.present
    implicitWidth: visible ? pill.implicitWidth : 0
    implicitHeight: visible ? pill.implicitHeight : 0

    BarPillButton {
        id: pill
        parentWindow: root.parentWindow
        description: "Batterie · " + text + " · détails"
        anchors.fill: parent

        LazyPopup {
            id: batteryLazy
            targetWindow: root.parentWindow
            anchor: pill
            popupComponent: Component {
                BatteryPopup {}
            }
        }

        onClicked: batteryLazy.toggle()

        icon: {
            if (BatteryService.charging) return "";
            if (root.percentage >= 95) return "󰁹";
            if (root.percentage >= 80) return "󰂂";
            if (root.percentage >= 70) return "󰂁";
            if (root.percentage >= 60) return "󰂀";
            if (root.percentage >= 50) return "󰁿";
            if (root.percentage >= 40) return "󰁾";
            if (root.percentage >= 30) return "󰁽";
            if (root.percentage >= 20) return "󰁼";
            if (root.percentage >= 10) return "󰁻";
            return "󰂎";
        }

        iconColor: BatteryService.charging ? Theme.success : (BatteryService.critical ? Theme.danger : (BatteryService.warning ? Theme.warning : Theme.accent))
        text: root.percentage + "%"
        textColor: BatteryService.critical ? Theme.danger : (isHovered ? Theme.textPrimary : Theme.textSecondary)
        customPaddingH: Theme.spacingSm
        customPaddingV: 1
    }
}
