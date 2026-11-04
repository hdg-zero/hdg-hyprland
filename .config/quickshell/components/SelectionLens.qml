import QtQuick
import QtQuick.Shapes
import "../theme"

// Lentille de sélection (« liquid glass ») : centre transparent teinté d'accent
// (22 % en haut à gauche, 14 % en bas à droite), lueur interne et bord fin.
// Remplace toute sélection en aplat gris (jour courant, bureau actif, résultat choisi…).
// En Noir mat : simple aplat `active` avec un trait.
Item {
    id: root

    property real radius: height / 2
    property color tint: Theme.accent
    property bool shown: true

    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.animDurationFast; easing.type: Theme.easingType } }

    readonly property real r: Math.min(radius, width / 2, height / 2)

    // Aplat Noir mat.
    Rectangle {
        visible: Theme.matte
        anchors.fill: parent
        radius: root.r
        color: Theme.active
        border.width: 1
        border.color: Theme.lensEdge
    }

    Shape {
        visible: !Theme.matte
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // Teinte principale, en haut à gauche.
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: root.width * 0.30; centerY: 0
                focalX: centerX; focalY: centerY
                centerRadius: Math.max(root.width, root.height) * 1.1
                GradientStop { position: 0.0; color: Theme.withAlpha(root.tint, 0.26) }
                GradientStop { position: 0.7; color: Theme.withAlpha(root.tint, 0.0) }
            }
            PathRectangle { x: 0; y: 0; width: root.width; height: root.height; radius: root.r }
        }
        // Contre-reflet, en bas à droite.
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: root.width * 0.85; centerY: root.height * 1.1
                focalX: centerX; focalY: centerY
                centerRadius: Math.max(root.width, root.height) * 0.9
                GradientStop { position: 0.0; color: Theme.withAlpha(root.tint, 0.16) }
                GradientStop { position: 0.6; color: Theme.withAlpha(root.tint, 0.0) }
            }
            PathRectangle { x: 0; y: 0; width: root.width; height: root.height; radius: root.r }
        }
        // Lueur blanche très légère (amplifie le fond, comme une loupe).
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.rgba(1, 1, 1, 0.025)
            PathRectangle { x: 0; y: 0; width: root.width; height: root.height; radius: root.r }
        }
    }

    // Bord : reflet `lensEdge` en haut à gauche, presque invisible au milieu, remontée en bas à droite.
    GlassRim {
        visible: !Theme.matte
        anchors.fill: parent
        radius: root.r
        thickness: 1
        highlight: Theme.withAlpha(Theme.lensEdge, Theme.lensEdge.a * 0.85)
        edge: Theme.withAlpha(Theme.lensEdge, Theme.lensEdge.a * 0.22)
    }
}
