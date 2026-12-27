pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme"
import "../../components"

// Liste du mode recherche presse-papiers (`:` dans le lanceur) : filtre les entrées
// de `cliphist list` au clavier, copie sur Entrée/clic et supprime via le bouton latéral.
Item {
    id: root

    property var entries: []
    property int selectedIndex: 0
    property bool loading: false
    property var targetScreen: null

    signal selectEntry(int idx)
    signal copyEntry(var entry)
    signal deleteEntry(var entry)

    Layout.fillWidth: true
    implicitHeight: entries.length === 0
        ? 110
        : Math.min(Math.round(Theme.relHeight(0.45, root.targetScreen)), Math.max(40, entries.length * 38))
    clip: true

    onSelectedIndexChanged: {
        if (entries.length > 0 && selectedIndex >= 0 && selectedIndex < entries.length) {
            clipList.positionViewAtIndex(selectedIndex, ListView.Contain);
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: root.entries.length === 0
        spacing: Theme.spacingXs

        Text {
            Layout.alignment: Qt.AlignHCenter
            font.family: Theme.iconFontFamily
            font.pixelSize: Math.round(Theme.fontSizeTitle * 1.4)
            color: Theme.textDisabled
            text: "󰅌"
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textDisabled
            textFormat: Text.PlainText
            text: root.loading ? "Chargement de l'historique…" : "Aucune entrée dans le presse-papiers"
        }
    }

    ListView {
        id: clipList
        reuseItems: true
        anchors.fill: parent
        visible: root.entries.length > 0
        model: root.entries
        spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        delegate: Rectangle {
            id: clipRow
            required property var modelData
            required property int index
            readonly property bool isSelected: index === root.selectedIndex

            width: clipList.width
            height: 34
            radius: Theme.radiusMedium
            color: (!isSelected && rowMouse.containsMouse) ? Theme.hover : "transparent"

            SelectionLens {
                anchors.fill: parent
                radius: Theme.radiusMedium
                shown: clipRow.isSelected
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                onClicked: function(mouse) {
                    if (mouse.button === Qt.MiddleButton) {
                        root.deleteEntry(clipRow.modelData);
                    } else {
                        root.selectEntry(clipRow.index);
                        root.copyEntry(clipRow.modelData);
                    }
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingMd
                anchors.rightMargin: Theme.spacingSm
                spacing: Theme.spacingSm

                Text {
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: clipRow.isSelected ? Theme.accent : Theme.textDisabled
                    textFormat: Text.PlainText
                    text: clipRow.modelData.isImage ? "󰋩" : "󰅍"
                }

                Text {
                    Layout.fillWidth: true
                    text: clipRow.modelData.preview
                    textFormat: Text.PlainText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: clipRow.isSelected ? Theme.textPrimary : Theme.textSecondary
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                PopupIconButton {
                    implicitWidth: 24
                    implicitHeight: 24
                    glyph: "󰅖"
                    description: "Supprimer cette entrée"
                    onClicked: root.deleteEntry(clipRow.modelData)
                }
            }
        }
    }
}
