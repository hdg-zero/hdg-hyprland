import QtQuick
import Quickshell
import "../../theme"
import ".."
import "../components"

BarPillButton {
    id: root

    readonly property int memPercent: SystemMetricsService.memPercent
    readonly property string memUsedGb: SystemMetricsService.memUsedGb
    readonly property string memTotalGb: SystemMetricsService.memTotalGb

    icon: "󰍛"
    iconColor: memPercent > 85 ? BarStyle.destructive : (memPercent > 70 ? BarStyle.warning : BarStyle.accentText)
    text: memPercent + "%"
    description: "RAM · " + text + " · clic droit : btop"
    customPaddingH: Theme.spacingSm
    customPaddingV: 1
    customWidth: BarStyle.metricWidth(screenWidth)

    onRightClicked: {
        Quickshell.execDetached(["kitty", "--title", "btop", "-e", "btop"]);
    }
}
