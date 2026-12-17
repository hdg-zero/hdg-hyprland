import QtQuick
import ".."
import "../../theme"
import "../../components"

PillButton {
    id: root
    property string description: ""
    readonly property real screenWidth: parentWindow && parentWindow.width > 0 ? parentWindow.width : Screen.width > 0 ? Screen.width : 1920
    labelFontFamily: Theme.fontFamily
    customRadius: Theme.radiusPill
    implicitHeight: Theme.pillHeight
    labelPixelSize: 12
    iconPixelSize: 14
    iconColor: active ? Theme.accent : Theme.textSecondary
    // Barre toujours affichée (risque de marquage OLED) : valeurs au repos en text-secondary.
    textColor: active || isHovered ? Theme.textPrimary : Theme.textSecondary
    hoverIconColor: iconColor
    hoverColor: Theme.hover
    activeColor: Theme.active
    baseColor: active ? Theme.active : "transparent"
    idleBorderColor: "transparent"
    hoverBorderColor: "transparent"
    Accessible.name: description || text
}
