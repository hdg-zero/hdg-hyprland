pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../components"
import "../../components"
import "../popups"

// Historique du presse-papiers (cliphist) : le clic ouvre ClipboardPopup.
// Pas d'ouverture au survol : la liste est relue à chaque ouverture.
BarPillButton {
    id: root

    description: "Presse-papiers"
    icon: "󰅌"
    customPaddingH: Theme.spacingSm
    customPaddingV: 1

    LazyPopup {
        id: clipboardLazy
        targetWindow: root.parentWindow
        anchor: root
        openOnHover: false
        popupComponent: Component {
            ClipboardPopup {}
        }
    }

    onClicked: clipboardLazy.toggle()
    onRightClicked: clipboardLazy.toggle()
}
