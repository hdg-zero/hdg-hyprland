pragma Singleton
import QtQuick
import "../theme"

// Alias des popups de barre vers les tokens Verre noir (theme/Theme.qml).
QtObject {
    readonly property color accent: Theme.accent
    readonly property color accentText: Theme.accent
    readonly property color activeSurface: Theme.active
    readonly property color activeBorder: Theme.rim
    readonly property color surface: Theme.fillSubtle
    readonly property color hoverSurface: Theme.hover
    readonly property color border: Theme.rim
    readonly property color handle: Theme.text
    readonly property color warning: Theme.warning
    readonly property color destructive: Theme.danger
    readonly property string fontFamily: Theme.fontFamily
    readonly property int padding: Theme.spacingLg
    readonly property int radius: Theme.radiusLarge
    readonly property int metricWidth: 300
    readonly property int metricHeight: 150
}
