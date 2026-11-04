import QtQuick
import QtQuick.Controls
import "../theme"

// Interrupteur Verre noir : piste creusée, remplissage accent quand il est actif,
// perle de verre qui s'étire à l'appui.
// Contrôlé : lier `checked` à l'état du service et le changer dans `onToggled`. Le clic ne
// modifie pas `checked` lui-même, pour que la liaison survive (état changé ailleurs, par
// exemple Ne pas déranger depuis la barre).
AbstractButton {
    id: root

    checkable: false
    onClicked: toggled()
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    implicitWidth: 46
    implicitHeight: 26
    padding: 0
    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked

    background: Item {
        Rectangle {
            id: track
            anchors.fill: parent
            radius: height / 2
            color: Theme.fillSubtle
            border.width: 1
            border.color: Theme.matte ? Theme.rim : Qt.rgba(1, 1, 1, 0.12)

            // Ombre interne : le haut de la piste est plus sombre (piste creusée).
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: height / 2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.45) }
                    GradientStop { position: 0.5; color: "transparent" }
                }
            }
        }

        // Remplissage accent, en fondu.
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            opacity: root.checked ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 250; easing.type: Theme.easingType } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Theme.accent }
                GradientStop { position: 1.0; color: Theme.withAlpha(Theme.accent, 0.45) }
            }
        }

        Rectangle {
            visible: root.visualFocus
            anchors.fill: parent
            anchors.margins: -3
            radius: height / 2
            color: "transparent"
            border.width: 2
            border.color: Theme.accent
        }
    }

    contentItem: Item {
        // Perle : 20 px au repos, 26 px quand on appuie.
        Rectangle {
            id: knob
            readonly property real pressedWidth: root.pressed ? 26 : 20
            width: pressedWidth
            height: 20
            y: 3
            x: root.checked ? root.width - 3 - width : 3
            radius: height / 2
            color: Theme.matte ? Theme.textSecondary : "white"
            gradient: Theme.matte ? null : pearl
            border.width: Theme.matte ? 0 : 1
            border.color: Qt.rgba(1, 1, 1, 0.9)

            Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
            Behavior on width { NumberAnimation { duration: 180; easing.type: Theme.easingType } }

            Gradient {
                id: pearl
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.97) }
                GradientStop { position: 0.55; color: Qt.rgba(235 / 255, 242 / 255, 248 / 255, 0.85) }
                GradientStop { position: 1.0; color: Qt.rgba(205 / 255, 216 / 255, 226 / 255, 0.8) }
            }
        }
    }
}
