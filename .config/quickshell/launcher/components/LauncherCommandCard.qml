pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../../components"

// Mode commande (`>`) : exécute la saisie ou une commande de l'historique dans le terminal.
Rectangle {
    id: root

    property string command: ""
    property var history: []
    // -1 : la commande saisie ; sinon l'indice dans l'historique.
    property int selectedIndex: -1

    signal launch(string command)

    Layout.fillWidth: true
    implicitHeight: cmdCol.implicitHeight + Theme.spacingLg * 2
    radius: Theme.radiusLarge
    color: Theme.fillSubtle
    border.color: Theme.fillSubtleEdge
    border.width: 1

    ColumnLayout {
        id: cmdCol
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Theme.spacingLg
        }
        spacing: Theme.spacingMd

        // En-tête de la carte terminal
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            LauncherGlyphTile { glyph: "󰆍" }

            ColumnLayout {
                Layout.fillWidth: true

                Text {
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.bold: true
                    color: Theme.textPrimary
                    text: "Exécuter dans le terminal"
                }
            }

            LauncherKeyHint { glyph: "󰌑"; text: "Entrée" }
        }

        // Boîte de prévisualisation du prompt terminal
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 44
            radius: Theme.radiusSmall
            color: Theme.ground
            border.color: (root.selectedIndex === -1 || promptMouse.containsMouse) ? Theme.withAlpha(Theme.accent, 0.55) : Theme.fillSubtleEdge
            border.width: 1

            Behavior on border.color { ColorAnimation { duration: Theme.animDurationFast } }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: Theme.spacingMd
                    rightMargin: Theme.spacingMd
                }
                spacing: Theme.spacingSm

                Text {
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.bold: true
                    color: Theme.accent
                    text: "$"
                }

                Text {
                    Layout.fillWidth: true
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    color: root.command !== "" ? Theme.textPrimary : Theme.textDisabled
                    textFormat: Text.PlainText
                    text: root.command !== "" ? root.command : "echo \"Bonjour monde\""
                    elide: Text.ElideMiddle
                }
            }

            MouseArea {
                id: promptMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.launch(root.command);
                }
            }
        }

        // Commandes les plus fréquentes, filtrées par la saisie
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingXs
            visible: root.history.length > 0

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXs

                Text {
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.accent
                    text: "󰋚"
                }

                Text {
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeTiny
                    font.bold: true
                    color: Theme.textSecondary
                    text: "COMMANDES FRÉQUENTES (TOP 5)"
                }
            }

            Repeater {
                model: root.history

                delegate: Rectangle {
                    id: historyItem
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    height: 34
                    radius: height / 2
                    color: Theme.fillSubtle
                    border.color: Theme.fillSubtleEdge
                    border.width: (root.selectedIndex === index || itemMouse.containsMouse) ? 0 : 1

                    // Commande choisie : lentille de verre.
                    SelectionLens {
                        anchors.fill: parent
                        shown: root.selectedIndex === historyItem.index || itemMouse.containsMouse
                    }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: Theme.spacingMd
                            rightMargin: Theme.spacingMd
                        }
                        spacing: Theme.spacingSm

                        Text {
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: (root.selectedIndex === historyItem.index || itemMouse.containsMouse) ? Theme.accent : Theme.textDisabled
                            text: "󰘳"
                        }

                        Text {
                            Layout.fillWidth: true
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: (root.selectedIndex === historyItem.index || itemMouse.containsMouse) ? Theme.textPrimary : Theme.textSecondary
                            textFormat: Text.PlainText
                            text: historyItem.modelData.command
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            implicitHeight: 18
                            implicitWidth: countTxt.implicitWidth + 10
                            radius: 9
                            color: Theme.hover

                            Text {
                                id: countTxt
                                anchors.centerIn: parent
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeTiny
                                color: Theme.textDisabled
                                textFormat: Text.PlainText
                                text: historyItem.modelData.count + "x"
                            }
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.launch(historyItem.modelData.command)
                    }
                }
            }
        }
    }
}
