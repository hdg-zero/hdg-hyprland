import QtQuick
import Quickshell
import "../../theme"
import ".."
import "../components"
import "../../components"
import "../popups"

// Sélecteur de fond d'écran et de thème : le clic ouvre WallpaperPopup.
// Pas d'ouverture au survol : la grille charge des vignettes, on ne la crée qu'à la demande.
BarPillButton {
    id: root

    property var parentWindow: null

    description: "Fond d'écran et thème"
    icon: "󰸉"
    customPaddingH: Theme.spacingSm
    customPaddingV: 1

    LazyPopup {
        id: wallpaperLazy
        targetWindow: root.parentWindow
        anchor: root
        openOnHover: false
        popupComponent: Component {
            WallpaperPopup {
                parentWindow: root.parentWindow
                anchorItem: root
            }
        }
    }

    onClicked: wallpaperLazy.toggle()
    onRightClicked: wallpaperLazy.toggle()
}
