import QtQuick
import "../../theme"
import "../components"
import "../../launcher"

BarPillButton {
    id: root
    description: "Lanceur"

    icon: "󰣇"
    iconColor: Theme.accent
    customPaddingH: Theme.spacingSm
    customPaddingV: 1
    
    onClicked: {
        LauncherService.toggle();
    }
}
