pragma Singleton
import QtQuick
import "../theme"

// Alias du panneau et des toasts vers les tokens Verre noir (theme/Theme.qml).
QtObject {
    readonly property color accent: Theme.accent
    readonly property color accentText: Theme.accent
    readonly property color activeSurface: Theme.active
    readonly property color activeBorder: Theme.rim
    readonly property color surface: Theme.fillSubtle
    readonly property color hoverSurface: Theme.hover
    readonly property color border: Theme.fillSubtleEdge
    readonly property color handle: Theme.text
    readonly property string fontFamily: Theme.fontFamily
}
