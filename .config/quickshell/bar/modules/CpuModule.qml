import QtQuick
import "../../theme"
import "../../services"
import ".."
import "../components"

BarPillButton {
    id: root

    readonly property int cpuUsage: SystemMetricsService.cpuUsage

    icon: "󰻠"
    iconColor: cpuUsage > 80 ? Theme.danger : (cpuUsage > 50 ? Theme.warning : Theme.accent)
    text: cpuUsage + "%"
    description: "CPU · " + text + " · clic droit : btop"
    customPaddingH: Theme.spacingSm
    customPaddingV: 1
    customWidth: Theme.metricWidth(screenWidth)

    onRightClicked: {
        Programs.openInTerminal("btop");
    }
}
