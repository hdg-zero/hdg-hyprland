pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../../theme"
import "../../components"
import "../../components/IconResolver.js" as IconResolver

// Liste du mode saut rapide (`@` dans le lanceur) : filtre les fenêtres Hyprland
// ouvertes et bascule instantanément vers la fenêtre sélectionnée.
Item {
    id: root

    property var windows: []
    property int selectedIndex: 0
    property var targetScreen: null

    signal selectWindow(int idx)
    signal activateWindow(var winEntry)

    Layout.fillWidth: true
    implicitHeight: windows.length === 0
        ? 110
        : Math.min(Math.round(Theme.relHeight(0.45, root.targetScreen)), Math.max(48, windows.length * 44))
    clip: true

    onSelectedIndexChanged: {
        if (windows.length > 0 && selectedIndex >= 0 && selectedIndex < windows.length) {
            winList.positionViewAtIndex(selectedIndex, ListView.Contain);
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: root.windows.length === 0
        spacing: Theme.spacingXs

        Text {
            Layout.alignment: Qt.AlignHCenter
            font.family: Theme.iconFontFamily
            font.pixelSize: Math.round(Theme.fontSizeTitle * 1.4)
            color: Theme.textDisabled
            text: "󰖯"
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textDisabled
            text: "Aucune fenêtre correspondante"
        }
    }

    ListView {
        id: winList
        anchors.fill: parent
        visible: root.windows.length > 0
        model: root.windows
        spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        delegate: Rectangle {
            id: winRow
            required property var modelData
            required property int index
            readonly property bool isSelected: index === root.selectedIndex
            readonly property var desktopEntry: modelData.appClass
                ? DesktopEntries.heuristicLookup(modelData.appClass)
                : null
            readonly property string iconSource: IconResolver.resolveWindowIcon(
                modelData.appClass,
                desktopEntry,
                function(name) { return Quickshell.iconPath(name, true); }
            )

            width: winList.width
            height: 40
            radius: Theme.radiusMedium
            color: (!isSelected && rowMouse.containsMouse) ? Theme.hover : "transparent"

            SelectionLens {
                anchors.fill: parent
                radius: Theme.radiusMedium
                shown: winRow.isSelected
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingMd
                anchors.rightMargin: Theme.spacingMd
                spacing: Theme.spacingSm

                Item {
                    implicitWidth: 22
                    implicitHeight: 22

                    IconImage {
                        id: winIcon
                        anchors.fill: parent
                        asynchronous: true
                        source: winRow.iconSource
                        visible: source !== "" && status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !winIcon.visible
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSizeMedium
                        color: winRow.isSelected ? Theme.accent : Theme.textSecondary
                        textFormat: Text.PlainText
                        text: IconResolver.getWindowFallbackIcon(winRow.modelData.appClass)
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: winRow.modelData.title
                        textFormat: Text.PlainText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: winRow.isSelected ? Font.DemiBold : Font.Medium
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: winRow.modelData.appClass
                        textFormat: Text.PlainText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMicro
                        color: Theme.textDisabled
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    visible: winRow.modelData.workspace !== ""
                    implicitHeight: 20
                    implicitWidth: wsText.implicitWidth + Theme.spacingSm * 2
                    radius: height / 2
                    color: winRow.modelData.activated ? Theme.withAlpha(Theme.accent, 0.20) : Theme.fillSubtle
                    border.width: 1
                    border.color: winRow.modelData.activated ? Theme.withAlpha(Theme.accent, 0.45) : Theme.fillSubtleEdge

                    Text {
                        id: wsText
                        anchors.centerIn: parent
                        text: "B" + winRow.modelData.workspace
                        textFormat: Text.PlainText
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                        color: winRow.modelData.activated ? Theme.accent : Theme.textSecondary
                    }
                }
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.selectWindow(winRow.index);
                    root.activateWindow(winRow.modelData);
                }
            }
        }
    }
}
