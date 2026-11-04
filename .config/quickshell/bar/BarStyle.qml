pragma Singleton
import QtQuick
import "../theme"

// Alias de barre vers les tokens Verre noir (theme/Theme.qml).
QtObject {
    readonly property color background: Theme.bar
    readonly property color accent: Theme.accent
    readonly property color accentText: Theme.accent
    readonly property color hoverSurface: Theme.hover
    readonly property color activeSurface: Theme.active
    readonly property color activeBorder: "transparent"
    readonly property color border: Theme.rim
    readonly property color warning: Theme.warning
    readonly property color destructive: Theme.danger
    readonly property color success: Theme.success
    readonly property string fontFamily: Theme.fontFamily
    readonly property int radius: Theme.radiusPill
    readonly property int pillHeight: Theme.pillHeight
    readonly property real fontSize: 12.5
    readonly property int taskSpacing: 6
    function metricWidth(width) { return Math.max(72, Math.round(width * Theme.moduleWidthPercentMetrics)); }
    function networkWidth(width) { return Math.max(90, Math.round(width * Theme.moduleWidthPercentNetwork)); }
    function musicWidth(width) {
        var extra = 2 * (metricWidth(width) - Math.round(width * Theme.moduleWidthPercentMetrics))
            + networkWidth(width) - Math.round(width * Theme.moduleWidthPercentNetwork);
        return Math.max(48, Math.round(width * Theme.moduleWidthPercentMpris) - extra);
    }
}
