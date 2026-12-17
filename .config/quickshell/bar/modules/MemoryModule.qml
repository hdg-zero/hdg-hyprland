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
    iconColor: memPercent > 85 ? Theme.danger : (memPercent > 70 ? Theme.warning : Theme.accent)
    text: memPercent + "%"
    description: "RAM · " + text + " · clic droit : btop"
    customPaddingH: Theme.spacingSm
    customPaddingV: 1
    customWidth: Theme.metricWidth(screenWidth)

    onRightClicked: {
        Quickshell.execDetached(["uwsm", "app", "--", "kitty", "--title", "btop", "-e", "btop"]);
    }
}
