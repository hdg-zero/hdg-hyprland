import QtQuick
import QtQuick.Layouts
import "../../theme"

// Champ de saisie du lanceur ; l'icône suit le mode (>, =, @, :).
Rectangle {
    id: root

    property string mode: "app"
    property alias text: searchInput.text

    signal accepted()
    signal moved(int delta)

    function reset(): void {
        searchInput.text = "";
        searchInput.forceActiveFocus();
    }

    Layout.fillWidth: true
    implicitHeight: 46
    radius: Theme.radiusMedium
    color: Theme.fillSubtle
    border.color: searchInput.activeFocus ? Theme.withAlpha(Theme.accent, 0.45) : Theme.fillSubtleEdge
    border.width: 1

    Behavior on border.color { ColorAnimation { duration: Theme.animDurationFast } }

    RowLayout {
        anchors {
            fill: parent
            leftMargin: Theme.spacingMd
            rightMargin: Theme.spacingMd
        }
        spacing: Theme.spacingSm

        // Icône de recherche adaptée au mode actif
        Text {
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.accent
            textFormat: Text.PlainText
            text: {
                if (root.mode === "command") return "󰆍";
                if (root.mode === "calc") return "󰃬";
                if (root.mode === "window") return "󰖯";
                if (root.mode === "clipboard") return "󰅌";
                return "󰍉";
            }
        }

        // Champ de saisie texte
        TextInput {
            id: searchInput
            Layout.fillWidth: true
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.textPrimary
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentInk
            selectByMouse: true
            activeFocusOnPress: true

            Text {
                anchors.fill: parent
                visible: !searchInput.text && !searchInput.activeFocus
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium
                color: Theme.textDisabled
                text: "App · > cmd · = calcul · @ fenêtres · : presse-papiers"
                elide: Text.ElideRight
            }

            onAccepted: root.accepted()

            Keys.onUpPressed: function(event) {
                root.moved(-1);
                event.accepted = true;
            }

            Keys.onDownPressed: function(event) {
                root.moved(1);
                event.accepted = true;
            }
        }

        // Bouton effacer la recherche
        Rectangle {
            visible: searchInput.text !== ""
            implicitWidth: 22
            implicitHeight: 22
            radius: width / 2
            color: clearSearchMouse.containsMouse ? Theme.active : "transparent"

            Text {
                anchors.centerIn: parent
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSizeTiny
                color: Theme.textSecondary
                text: "󰅖"
            }

            MouseArea {
                id: clearSearchMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.reset()
            }
        }
    }
}
