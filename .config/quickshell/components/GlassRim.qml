import QtQuick
import QtQuick.Shapes
import "../theme"

// Contour spéculaire d'une plaque de verre : anneau de `thickness` px rempli d'un dégradé
// (reflet `highlight` en haut à gauche, puis `edge`). Un Rectangle QML ne sait pas dessiner
// une bordure en dégradé ; un Shape à deux sous-chemins (règle pair-impair) le fait sans
// shader ni passe hors écran. À poser en dernier enfant, en anchors.fill sur sa plaque.
Shape {
    id: root

    property real radius: Theme.radiusLarge
    property real thickness: 1
    property color highlight: Theme.rimHighlight
    property color edge: Theme.rim

    readonly property real r: Math.min(radius, width / 2, height / 2)
    readonly property real ri: Math.max(0, r - thickness)

    preferredRendererType: Shape.CurveRenderer
    enabled: false   // purement décoratif : ne capte jamais la souris

    ShapePath {
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        fillGradient: LinearGradient {
            x1: 0; y1: 0
            x2: root.width * 0.82; y2: root.height
            GradientStop { position: 0.0; color: root.highlight }
            GradientStop { position: 0.28; color: root.edge }
            GradientStop { position: 1.0; color: root.edge }
        }

        PathRectangle {
            x: 0; y: 0
            width: root.width; height: root.height
            radius: root.r
        }
        PathRectangle {
            x: root.thickness; y: root.thickness
            width: Math.max(0, root.width - root.thickness * 2)
            height: Math.max(0, root.height - root.thickness * 2)
            radius: root.ri
        }
    }
}
