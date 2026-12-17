import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../../components"
import "../"

// Carte du mode calculatrice (`=` dans le lanceur) : affiche le résultat évalué
// sans eval() et permet de le copier d'un appui sur Entrée ou d'un clic.
Rectangle {
    id: root

    property string expression: ""
    property var result: ({ ok: false, error: "" })

    Layout.fillWidth: true
    implicitHeight: calcCol.implicitHeight + Theme.spacingLg * 2
    radius: Theme.radiusLarge
    color: Theme.fillSubtle
    border.color: (result.ok || calcMouse.containsMouse)
        ? Theme.withAlpha(Theme.accent, 0.45)
        : Theme.fillSubtleEdge
    border.width: 1

    Behavior on border.color {
        ColorAnimation { duration: Theme.animDurationFast }
    }

    ColumnLayout {
        id: calcCol
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Theme.spacingLg
        }
        spacing: Theme.spacingMd

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            Rectangle {
                width: 36
                height: 36
                radius: Theme.radiusSmall
                color: Theme.withAlpha(Theme.accent, 0.15)
                border.color: Theme.accent
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSizeLarge
                    color: Theme.accent
                    text: "󰃬"
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.bold: true
                    color: Theme.textPrimary
                    text: "Calculatrice"
                }

                Text {
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeTiny
                    color: Theme.textSecondary
                    text: root.expression !== "" ? root.expression : "Ex. 256 * 1,2 · sqrt(144) · 2^10 · pi * 4"
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                visible: root.result.ok
                height: 24
                implicitWidth: copyHintRow.implicitWidth + Theme.spacingSm * 2
                radius: Theme.radiusSmall
                color: Theme.hover
                border.color: Theme.fillSubtleEdge
                border.width: 1

                RowLayout {
                    id: copyHintRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.accent
                        text: "󰆏"
                    }

                    Text {
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeTiny
                        font.bold: true
                        color: Theme.textPrimary
                        text: "Entrée · Copier"
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 54
            radius: Theme.radiusMedium
            color: Theme.ground
            border.color: root.result.ok ? Theme.withAlpha(Theme.accent, 0.45) : Theme.fillSubtleEdge
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingMd
                anchors.rightMargin: Theme.spacingMd
                spacing: Theme.spacingSm

                Text {
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.bold: true
                    color: Theme.accent
                    text: "="
                }

                Text {
                    Layout.fillWidth: true
                    text: root.result.ok
                        ? root.result.formatted
                        : (root.expression === "" ? "Saisis une expression…" : (root.result.error || "…"))
                    textFormat: Text.PlainText
                    font.family: Theme.monoFontFamily
                    font.pixelSize: root.result.ok ? Theme.fontSizeTitle : Theme.fontSizeSmall
                    font.weight: root.result.ok ? Font.DemiBold : Font.Normal
                    font.features: { "tnum": 1 }
                    color: root.result.ok ? Theme.textPrimary : Theme.textDisabled
                    elide: Text.ElideRight
                }
            }
        }
    }

    MouseArea {
        id: calcMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.result.ok
        cursorShape: root.result.ok ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.result.ok) {
                LauncherService.copyText(root.result.formatted);
            }
        }
    }
}
