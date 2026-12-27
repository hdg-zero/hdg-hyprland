pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../theme"
import "../../components"
import ".."

// Grille d'applications : 5 colonnes, centrée quand il y en a moins.
Item {
    id: root

    required property var targetScreen
    property var apps: []
    property int selectedIndex: 0

    signal launch(int index)

    // Garde l'application choisie visible pendant la navigation au clavier.
    onSelectedIndexChanged: appGrid.positionViewAtIndex(root.selectedIndex, GridView.Contain)

    Layout.fillWidth: true
    implicitHeight: Math.min(Math.round(Theme.relHeight(0.55, root.targetScreen)), Math.max(140, Math.ceil(Math.min(10, root.apps.length) / 5.0) * 140))
    clip: true

    // État vide
    ColumnLayout {
        anchors.centerIn: parent
        visible: root.apps.length === 0
        spacing: Theme.spacingXs

        Text {
            Layout.alignment: Qt.AlignHCenter
            font.family: Theme.iconFontFamily
            font.pixelSize: Math.round(Theme.fontSizeTitle * 1.6)
            color: Theme.textDisabled
            text: "󰱵"
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textDisabled
            text: "Aucune application trouvée"
        }
    }

    // Grille avec marges de sécurité anti-clipping et centrage dynamique si moins de 5 éléments
    GridView {
        id: appGrid
        visible: root.apps.length > 0
        model: root.apps

        // Marges de sécurité latérales évitant tout rognage de bordure lors du grossissement / sélection
        readonly property int sidePadding: 8
        readonly property int availableWidth: Math.max(100, root.width - (sidePadding * 2))
        readonly property int defaultCellWidth: Math.floor(availableWidth / 5)

        // Centrage dynamique si moins de 5 éléments
        width: root.apps.length < 5 ? (root.apps.length * defaultCellWidth) : (defaultCellWidth * 5)
        height: parent.height
        anchors.horizontalCenter: parent.horizontalCenter

        cellWidth: defaultCellWidth
        cellHeight: 140

        delegate: Item {
            id: delegateRoot
            required property var modelData
            required property int index

            width: appGrid.cellWidth
            height: appGrid.cellHeight

            readonly property bool isSelected: (index === root.selectedIndex)

            Rectangle {
                id: appCard
                anchors {
                    fill: parent
                    margins: 6
                }
                radius: Theme.radiusLarge
                color: appMouse.containsMouse && !delegateRoot.isSelected ? Theme.hover : "transparent"
                scale: (appMouse.containsMouse || delegateRoot.isSelected) ? 1.04 : 1.0

                Behavior on scale { NumberAnimation { duration: Theme.animDurationSlow; easing.type: Theme.openEasingType; easing.overshoot: Theme.openOvershoot } }
                Behavior on color { ColorAnimation { duration: Theme.animDurationFast } }

                // Résultat choisi : lentille de verre, jamais d'aplat gris.
                SelectionLens {
                    anchors.fill: parent
                    radius: Theme.radiusLarge
                    shown: delegateRoot.isSelected
                }

                ColumnLayout {
                    anchors {
                        fill: parent
                        margins: Theme.spacingMd
                    }
                    spacing: Theme.spacingSm

                    Item { Layout.fillHeight: true }

                    // Conteneur d'icône avec repli visuel garanti
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 52
                        implicitHeight: 52

                        readonly property string iconSrc: LauncherService.resolveAppIcon(delegateRoot.modelData)

                        IconImage {
                            id: appIconImg
                            anchors.fill: parent
                            asynchronous: true
                            visible: parent.iconSrc !== ""
                            source: parent.iconSrc
                        }

                        // Badge de remplacement moderne avec icône thématique Nerd Font quand aucune icône image n'est disponible
                        Rectangle {
                            anchors.fill: parent
                            visible: parent.iconSrc === ""
                            radius: Theme.radiusLarge
                            color: delegateRoot.isSelected ? Theme.withAlpha(Theme.accent, 0.18) : Theme.fillSubtle
                            border.color: delegateRoot.isSelected ? Theme.withAlpha(Theme.accent, 0.45) : Theme.fillSubtleEdge
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Math.round(Theme.fontSizeTitle * 1.6)
                                color: delegateRoot.isSelected ? Theme.accent : Theme.textSecondary
                                textFormat: Text.PlainText
                                text: LauncherService.getFallbackIcon(delegateRoot.modelData)
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // Nom de l'application centré sous l'icône, visible uniquement lors de la sélection ou du survol
                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: true
                        color: Theme.textPrimary
                        textFormat: Text.PlainText
                        text: delegateRoot.modelData.name || "App"
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        opacity: (delegateRoot.isSelected || appMouse.containsMouse) ? 1.0 : 0.0

                        Behavior on opacity { NumberAnimation { duration: Theme.animDurationFast } }
                    }
                }

                MouseArea {
                    id: appMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.launch(delegateRoot.index)
                }
            }
        }
    }
}
