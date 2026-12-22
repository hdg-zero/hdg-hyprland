import QtQuick
import "../../theme"
import ".."
import "../components"

BarPillButton {
    id: root
    description: "Luminosité · " + text

    readonly property int brightnessPercent: BacklightService.percent
    readonly property var icons: ["", "", "", "󰃝", "󰃞", "󰃟", "󰃠"]

    icon: {
        var idx = Math.floor((brightnessPercent / 100) * (icons.length - 1));
        idx = Math.max(0, Math.min(icons.length - 1, idx));
        return icons[idx];
    }

    iconColor: Theme.accent
    text: brightnessPercent + "%"
    textColor: Theme.textPrimary
    customPaddingH: Theme.spacingSm
    customPaddingV: 1

    onIsHoveredChanged: {
        if (isHovered) {
            BacklightService.refresh();
        }
    }

    onScrolled: function(steps) { BacklightService.adjust(3 * steps); }
}
