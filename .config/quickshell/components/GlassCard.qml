import QtQuick
import "../theme"

// Plaque de verre Verre noir : teinte `glass` sur le flou Hyprland, contour spéculaire
// (GlassRim) et lumière interne de 1 px en haut. En Noir mat, la teinte devient opaque et
// le contour un simple trait sombre.
// Les enfants déclarés vont dans `contentItem`, sous le contour.
Item {
    id: root

    property color customColor: Theme.glass
    property color customBorderColor: Theme.rim
    property color highlightColor: Theme.rimHighlight
    property real customRadius: Theme.radiusLarge
    property bool sheen: true
    readonly property alias radius: plate.radius
    default property alias content: contentItem.data

    Rectangle {
        id: plate
        anchors.fill: parent
        radius: root.customRadius
        color: root.customColor
        Behavior on color { ColorAnimation { duration: Theme.animDurationFast; easing.type: Theme.easingType } }
    }

    // Lumière interne : trait clair de 1 px sous le bord supérieur, hors des coins arrondis.
    Rectangle {
        visible: root.sheen && !Theme.matte
        x: Math.min(root.customRadius, root.width / 2)
        width: Math.max(0, root.width - x * 2)
        y: 1
        height: 1
        color: Theme.sheen
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }

    GlassRim {
        anchors.fill: parent
        radius: root.customRadius
        highlight: root.highlightColor
        edge: root.customBorderColor
    }
}
