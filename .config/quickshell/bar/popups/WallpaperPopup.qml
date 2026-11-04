import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../theme"
import "../../components"
import "../../wallpaper"

// Grille 3 × 3 de fonds d'écran, puis les réglages de thème (accent assorti, Noir mat).
ModulePopup {
    id: root

    cardWidth: 340
    cardHeight: contentColumn.implicitHeight + PopupStyle.padding * 2

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingMd

        PopupText {
            text: "Fond d'écran"
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }

        // Deux groupes : tes images, puis les fonds de la maquette Verre noir.
        Repeater {
            model: [
                { group: "photos", title: "TES IMAGES" },
                { group: "verre-noir", title: "VERRE NOIR" }
            ]

            delegate: ColumnLayout {
                id: section
                required property var modelData
                Layout.fillWidth: true
                spacing: Theme.spacingSm

                PopupText {
                    text: section.modelData.title
                    font.pixelSize: Theme.fontSizeEyebrow
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.6
                    color: Theme.textDisabled
                }

                GridLayout {
                    id: grid
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: Theme.spacingSm
                    rowSpacing: Theme.spacingSm
                    readonly property real cellWidth: Math.floor((contentColumn.width - columnSpacing * 2) / 3)

                    Repeater {
                        model: WallpaperService.wallpapersIn(section.modelData.group)

                        delegate: Item {
                            id: thumb
                            required property var modelData
                            required property int index
                            readonly property bool selected: modelData.path === WallpaperService.currentPath

                            Layout.preferredWidth: grid.cellWidth
                            Layout.preferredHeight: Math.round(grid.cellWidth * 10 / 16)
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.name
                            Accessible.checked: selected

                            // Contour de sélection : accent mêlé de blanc, 1 px, décalé de 2 px.
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -3
                                radius: 13
                                color: "transparent"
                                border.width: 1
                                border.color: Theme.withAlpha(Qt.tint(Theme.accent, Qt.rgba(1, 1, 1, 0.25)), 0.75)
                                visible: thumb.selected
                            }

                            Rectangle {
                                id: frame
                                anchors.fill: parent
                                radius: 10
                                color: Theme.ground
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: "file://" + thumb.modelData.path
                                    // Décodage réduit : les images d'origine font jusqu'à 9071 px de large.
                                    sourceSize.width: 192
                                    sourceSize.height: 120
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    smooth: true
                                }

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    height: 22
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: "transparent" }
                                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.6) }
                                    }
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.bottom: parent.bottom
                                    anchors.leftMargin: 6
                                    anchors.bottomMargin: 4
                                    text: thumb.modelData.name
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: Theme.textPrimary
                                }

                                // Pastille d'accent associée au fond.
                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 5
                                    width: 8; height: 8; radius: 4
                                    color: thumb.modelData.accent
                                    border.width: 1
                                    border.color: Qt.rgba(0, 0, 0, 0.5)
                                }
                            }

                            // Bord fin des vignettes (comme les plaques).
                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: "transparent"
                                border.width: 1
                                border.color: thumbMouse.containsMouse ? Theme.rimHighlight : Theme.rim
                            }

                            MouseArea {
                                id: thumbMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: WallpaperService.setWallpaper(thumb.modelData.path)
                            }
                        }
                    }
                }
            }
        }

        // Réglages de thème, dans un groupe secondaire (fill-subtle).
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: settingsColumn.implicitHeight + Theme.spacingSm * 2
            radius: Theme.radiusMedium
            color: Theme.fillSubtle
            border.width: 1
            border.color: Theme.fillSubtleEdge

            ColumnLayout {
                id: settingsColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spacingSm
                anchors.leftMargin: Theme.spacingMd
                spacing: Theme.spacingSm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingSm
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        PopupText { text: "Thème assorti"; font.pixelSize: 12; font.weight: Font.Medium }
                        PopupText { Layout.fillWidth: true; text: "L'accent suit le fond d'écran"; font.pixelSize: 11; color: Theme.textDisabled }
                    }
                    GlassSwitch {
                        checked: WallpaperService.matchAccent
                        Accessible.name: "Thème assorti"
                        onToggled: WallpaperService.setMatchAccent(!WallpaperService.matchAccent)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingSm
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        PopupText { text: "Noir mat"; font.pixelSize: 12; font.weight: Font.Medium }
                        PopupText { Layout.fillWidth: true; text: "Opaque, sans flou : économise le GPU"; font.pixelSize: 11; color: Theme.textDisabled }
                    }
                    GlassSwitch {
                        checked: WallpaperService.matte
                        Accessible.name: "Noir mat"
                        onToggled: WallpaperService.setMatte(!WallpaperService.matte)
                    }
                }
            }
        }
    }
}
