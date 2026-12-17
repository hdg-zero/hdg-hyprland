import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../components"
import "../../components/Formatters.js" as Formatters

ModulePopup {
    id: root

    property string fullTime: "00:00:00"
    property string fullDate: ""
    property string uptimeStr: "N/A"

    property date now: new Date()
    readonly property int currentYear: now.getFullYear()
    readonly property int currentMonth: now.getMonth()
    readonly property int currentDay: now.getDate()

    property int viewYear: now.getFullYear()
    property int viewMonth: now.getMonth()
    readonly property bool isViewingCurrentMonth: viewYear === currentYear && viewMonth === currentMonth

    cardWidth: 300
    cardHeight: contentColumn.implicitHeight + Theme.popupPadding * 2

    readonly property var monthNames: [
        "Janvier", "Février", "Mars", "Avril", "Mai", "Juin",
        "Juillet", "Août", "Septembre", "Octobre", "Novembre", "Décembre"
    ]
    readonly property var dayNames: [
        "Dimanche", "Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi"
    ]

    function updateDateTime() {
        var d = new Date();
        root.now = d;
        var h = String(d.getHours()).padStart(2, "0");
        var m = String(d.getMinutes()).padStart(2, "0");
        var s = String(d.getSeconds()).padStart(2, "0");
        root.fullTime = h + ":" + m + ":" + s;

        var dayName = root.dayNames[d.getDay()];
        var monthName = root.monthNames[d.getMonth()];
        root.fullDate = dayName + " " + d.getDate() + " " + monthName + " " + d.getFullYear();
    }

    function shiftMonth(delta) {
        var total = root.viewYear * 12 + root.viewMonth + delta;
        root.viewYear = Math.floor(total / 12);
        root.viewMonth = ((total % 12) + 12) % 12;
    }

    function resetToToday() {
        var d = new Date();
        root.now = d;
        root.viewYear = d.getFullYear();
        root.viewMonth = d.getMonth();
    }

    onIsOpenChanged: if (isOpen) resetToToday()

    readonly property var calendarModel: Formatters.buildCalendarCells(
        root.viewYear,
        root.viewMonth,
        root.currentYear,
        root.currentMonth,
        root.currentDay
    )

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        watchChanges: false
        preload: true
        onLoaded: { if (root.isOpen) root.consumeUptime(); }
    }

    function updateUptime() {
        uptimeFile.reload();
    }

    function consumeUptime() {
        var txt = uptimeFile.text();
        if (!txt) return;
        root.uptimeStr = Formatters.formatUptime(parseFloat(txt.split(" ")[0]));
    }
    Timer { interval: 1000; running: root.isOpen; repeat: true; triggeredOnStart: true; onTriggered: root.updateDateTime() }
    Timer { interval: 60000; running: root.isOpen; repeat: true; triggeredOnStart: true; onTriggered: root.updateUptime() }
    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingSm
        PopupText { text: root.fullTime; font.pixelSize: Theme.fontSizeValue; font.weight: Font.DemiBold; font.letterSpacing: -0.8 }
        PopupText { Layout.fillWidth: true; text: root.fullDate; font.pixelSize: 11; color: Theme.textSecondary }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingXs

            PopupIconButton {
                implicitWidth: 24
                implicitHeight: 24
                glyph: "󰅁"
                description: "Mois précédent"
                onClicked: root.shiftMonth(-1)
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: 24

                PopupText {
                    anchors.centerIn: parent
                    text: root.monthNames[root.viewMonth] + " " + root.viewYear
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: root.isViewingCurrentMonth ? Theme.textPrimary : Theme.accent
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.isViewingCurrentMonth
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.resetToToday()
                }
            }

            PopupIconButton {
                implicitWidth: 24
                implicitHeight: 24
                glyph: "󰅂"
                description: "Mois suivant"
                onClicked: root.shiftMonth(1)
            }
        }
        GridLayout {
            id: calendarGrid
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            readonly property int cellWidth: Math.max(1, Math.floor((contentColumn.width - 6 * columnSpacing) / 7))
            columns: 7
            columnSpacing: 3
            rowSpacing: 3
            Repeater {
                model: ["L", "M", "M", "J", "V", "S", "D"]
                delegate: PopupText {
                    required property string modelData
                    Layout.minimumWidth: calendarGrid.cellWidth
                    Layout.preferredWidth: calendarGrid.cellWidth
                    Layout.maximumWidth: calendarGrid.cellWidth
                    Layout.preferredHeight: 20
                    text: modelData
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 9
                    color: Theme.textSecondary
                }
            }
            Repeater {
                model: root.calendarModel
                delegate: Rectangle {
                    required property var modelData
                    Layout.minimumWidth: calendarGrid.cellWidth
                    Layout.preferredWidth: calendarGrid.cellWidth
                    Layout.maximumWidth: calendarGrid.cellWidth
                    Layout.preferredHeight: 27
                    radius: height / 2
                    color: "transparent"
                    // Jour courant : lentille de verre, jamais d'aplat gris.
                    SelectionLens { anchors.fill: parent; shown: parent.modelData.isToday }
                    PopupText {
                        anchors.centerIn: parent
                        text: parent.modelData.day > 0 ? parent.modelData.day : ""
                        font.pixelSize: 11
                        font.weight: parent.modelData.isToday ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            PopupGlyph { text: "󰥔"; font.pixelSize: 13; color: Theme.textSecondary }
            PopupText { Layout.fillWidth: true; text: root.uptimeStr; font.pixelSize: 11; color: Theme.textSecondary }
        }
    }
}
