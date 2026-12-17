import QtQuick
import Quickshell
import "../../theme"
import ".."
import "../components"
import "../../caffeine"

BarPillButton {
    id: root

    active: CaffeineService.active
    description: CaffeineService.active ? "Caféine activée" : "Caféine désactivée"
    icon: CaffeineService.active ? "󰅶" : "󰾪"
    iconColor: CaffeineService.active ? Theme.accent : Theme.textDisabled
    text: CaffeineService.active ? "ON" : ""
    textColor: CaffeineService.active ? Theme.accent : Theme.textSecondary
    customPaddingH: Theme.spacingSm
    customPaddingV: 1

    onClicked: {
        CaffeineService.toggle();
    }

}
