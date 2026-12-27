pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../components"
import "../../components"
import "../popups"

BarPillButton {
    id: root
    description: "Menu de session"

    LazyPopup {
        id: pwrLazy
        targetWindow: root.parentWindow
        anchor: root
        popupComponent: Component {
            PowerPopup {}
        }
    }

    icon: "⏻"
    iconColor: Theme.danger
    customPaddingH: Theme.spacingSm
    customPaddingV: 1

    onClicked: {
        pwrLazy.toggle();
    }

    onRightClicked: {
        pwrLazy.toggle();
    }
}
