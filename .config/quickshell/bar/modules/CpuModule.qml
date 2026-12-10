import QtQuick
import Quickshell
import "../../theme"
import ".."
import "../components"

BarPillButton {
    id: root

    readonly property int cpuUsage: SystemMetricsService.cpuUsage

    icon: "󰻠"
    iconColor: cpuUsage > 80 ? BarStyle.destructive : (cpuUsage > 50 ? BarStyle.warning : BarStyle.accentText)
    text: cpuUsage + "%"
    description: "CPU · " + text + " · clic droit : btop"
    customPaddingH: Theme.spacingSm
    customPaddingV: 1
    customWidth: BarStyle.metricWidth(screenWidth)

    onRightClicked: {
        Quickshell.execDetached(["kitty", "--title", "btop", "-e", "btop"]);
    }
}
