import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../theme"
import "../"

ColumnLayout {
    id: root

    property var targetScreen: null
    property bool isHydrating: false
    property bool userEdited: false
    property bool clearArmed: false
    spacing: Theme.spacingSm

    Timer {
        id: clearArmTimer
        interval: 3000
        repeat: false
        onTriggered: root.clearArmed = false
    }

    // Synchronisation avec le singleton NotificationService (préservé en mémoire lors
    // des destructions/recréations du Loader dans shell.qml)
    function loadNotes() {
        if (notesEdit.text !== NotificationService.scratchpadText) {
            root.isHydrating = true;
            notesEdit.text = NotificationService.scratchpadText;
            if (notesEdit.activeFocus) {
                notesEdit.cursorPosition = notesEdit.text.length;
            }
            root.isHydrating = false;
        }
    }

    // Activation directe du focus et positionnement du curseur à la fin du texte.
    // Doc Qt Quick TextEdit (https://doc.qt.io/qt-6/qml-qtquick-textedit.html) :
    // forceActiveFocus() prend le focus d'entrée clavier et cursorPosition place le point d'insertion.
    function focusEditor() {
        notesEdit.forceActiveFocus();
        notesEdit.cursorPosition = notesEdit.text.length;
    }

    Component.onCompleted: {
        loadNotes();
        Qt.callLater(focusEditor);
    }

    Connections {
        target: NotificationService
        function onScratchpadTextChanged() {
            if (!root.userEdited) root.loadNotes();
        }
    }

    Component.onDestruction: {
        if (root.userEdited) NotificationService.flushNotes(notesEdit.text);
        else NotificationService.flushNotes();
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingXs

        Text {
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeTiny
            color: Theme.textSecondary
            text: "Bloc-notes"
        }
        Item { Layout.fillWidth: true }
        PanelIconButton {
            implicitWidth: 28
            implicitHeight: 28
            glyph: "󰆏"
            description: "Copier les notes"
            onClicked: Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "--", notesEdit.text])
        }
        PanelIconButton {
            implicitWidth: 28
            implicitHeight: 28
            glyph: "󰃢"
            description: root.clearArmed ? "Cliquer à nouveau pour effacer les notes" : "Effacer les notes"
            enabled: NotificationService.scratchpadLoaded && notesEdit.text.length > 0
            selected: root.clearArmed
            destructive: root.clearArmed
            onClicked: {
                if (!root.clearArmed) {
                    root.clearArmed = true;
                    clearArmTimer.restart();
                    return;
                }
                root.clearArmed = false;
                clearArmTimer.stop();
                root.userEdited = true;
                notesEdit.text = "";
                NotificationService.updateNotes("");
                NotificationService.flushNotes("");
                root.focusEditor();
            }
        }
    }

    // ==========================================
    // ZONE D'ÉDITION DU BLOC-NOTES
    // ==========================================
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Theme.relHeight(Theme.scratchpadHeightRatio, root.targetScreen)
        Layout.minimumHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        radius: Theme.radiusMedium
        color: Theme.fillSubtle
        border.color: notesEdit.activeFocus ? Theme.withAlpha(Theme.accent, 0.45) : Theme.fillSubtleEdge
        border.width: 1

        Behavior on border.color { ColorAnimation { duration: Theme.animDurationFast } }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: {
                notesEdit.forceActiveFocus();
            }
        }

        Flickable {
            id: notesFlickable
            anchors.fill: parent
            anchors.margins: Theme.spacingSm
            contentWidth: width
            contentHeight: Math.max(height, notesEdit.contentHeight)
            interactive: notesEdit.contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            function ensureVisible(r) {
                if (contentY >= r.y) {
                    contentY = r.y;
                } else if (contentY + height <= r.y + r.height) {
                    contentY = r.y + r.height - height;
                }
            }

            TextEdit {
                id: notesEdit
                focus: true
                readOnly: !NotificationService.scratchpadLoaded
                width: notesFlickable.width
                height: Math.max(notesFlickable.height, contentHeight)
                font.family: Theme.monoFontFamily
                font.pixelSize: Theme.fontSizeTiny
                color: Theme.textPrimary
                selectionColor: Theme.accent
                selectedTextColor: Theme.backgroundSolid
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                activeFocusOnPress: true

                onCursorRectangleChanged: notesFlickable.ensureVisible(cursorRectangle)

                Keys.onEscapePressed: function(event) {
                    NotificationService.panelVisible = false;
                    event.accepted = true;
                }

                Text {
                    anchors.fill: parent
                    visible: !notesEdit.text && !notesEdit.activeFocus
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeTiny
                    color: Theme.textDisabled
                    text: "Noter rapidement quelque chose..."
                }

                onTextChanged: {
                    root.clearArmed = false;
                    clearArmTimer.stop();
                    if (!root.isHydrating && notesEdit.text !== NotificationService.scratchpadText) {
                        root.userEdited = true;
                        NotificationService.updateNotes(notesEdit.text);
                    }
                }
            }
        }
    }
}
