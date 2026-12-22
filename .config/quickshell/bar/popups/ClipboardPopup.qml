pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../theme"
import "../../components"
import "../../services"

// Explorateur de l'historique cliphist : clic = recopier l'entrée, clic milieu = la supprimer.
ModulePopup {
    id: root

    readonly property var entries: ClipboardService.filter("")
    property bool wipeArmed: false

    Timer {
        id: wipeArmTimer
        interval: 3000
        repeat: false
        onTriggered: root.wipeArmed = false
    }

    cardWidth: 340
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    onIsOpenChanged: {
        if (isOpen) {
            ClipboardService.refresh();
        } else {
            root.wipeArmed = false;
            wipeArmTimer.stop();
            ClipboardService.clearCache();
        }
    }

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            PopupText {
                Layout.fillWidth: true
                text: "Presse-papiers"
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
            PopupIconButton {
                glyph: "󰩺"
                description: root.wipeArmed ? "Cliquer à nouveau pour tout effacer" : "Tout effacer"
                enabled: root.entries.length > 0
                selected: root.wipeArmed
                destructive: root.wipeArmed
                onClicked: {
                    if (!root.wipeArmed) {
                        root.wipeArmed = true;
                        wipeArmTimer.restart();
                        return;
                    }
                    root.wipeArmed = false;
                    ClipboardService.wipe();
                }
            }
        }

        PopupText {
            visible: root.entries.length === 0
            text: "Historique vide"
            font.pixelSize: 12
            opacity: 0.6
        }

        ListView {
            id: historyList
            reuseItems: true
            visible: root.entries.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(360, root.entries.length * 30)
            model: ScriptModel {
                values: root.entries
                objectProp: "raw"
            }
            spacing: 2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            delegate: Rectangle {
                id: entryItem
                required property var modelData

                width: historyList.width
                height: 28
                radius: height / 2
                color: "transparent"
                Accessible.name: modelData.preview

                SelectionLens { anchors.fill: parent; shown: entryMouse.containsMouse }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 7
                    anchors.rightMargin: 7
                    spacing: Theme.spacingMd

                    PopupGlyph {
                        text: entryItem.modelData.isImage ? "󰋩" : "󰅍"
                        font.pixelSize: 13
                        opacity: 0.7
                    }

                    PopupText {
                        Layout.fillWidth: true
                        text: entryItem.modelData.preview
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                MouseArea {
                    id: entryMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton

                    onClicked: function(mouse) {
                        if (mouse.button === Qt.MiddleButton) {
                            ClipboardService.remove(entryItem.modelData.raw);
                        } else {
                            ClipboardService.copy(entryItem.modelData.raw);
                            root.close();
                        }
                    }
                }
            }
        }

        PopupText {
            visible: root.entries.length > 0
            text: "Clic : recopier · milieu : suppr. · ':' lanceur"
            font.pixelSize: 11
            color: Theme.textDisabled
        }
    }
}
