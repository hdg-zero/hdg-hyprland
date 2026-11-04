import QtQuick
import ".."
import "../../theme"
import "../../components"

PillButton {
    id: root
    property string description: ""
    readonly property real screenWidth: parentWindow && parentWindow.width > 0 ? parentWindow.width : Screen.width > 0 ? Screen.width : 1920
    labelFontFamily: BarStyle.fontFamily
    customRadius: BarStyle.radius
    implicitHeight: BarStyle.pillHeight
    labelPixelSize: 12
    iconPixelSize: 14
    iconColor: active ? Theme.accent : Theme.textSecondary
    // Barre toujours affichée (risque de marquage OLED) : valeurs au repos en text-secondary.
    textColor: active || isHovered ? Theme.textPrimary : Theme.textSecondary
    hoverIconColor: iconColor
    hoverColor: BarStyle.hoverSurface
    activeColor: BarStyle.activeSurface
    baseColor: active ? BarStyle.activeSurface : "transparent"
    idleBorderColor: "transparent"
    hoverBorderColor: "transparent"
    Accessible.name: description || text
}
