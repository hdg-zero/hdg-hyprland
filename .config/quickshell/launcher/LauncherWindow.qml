import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../theme"
import "../components"
import "./components"

PanelWindow {
    id: root

    property var modelData: null
    property var targetScreen: null
    screen: targetScreen || modelData

    readonly property bool isCurrentMonitor: {
        if (!root.screen) return true;
        var focused = Hyprland.focusedMonitor;
        var current = Hyprland.monitorFor(root.screen);
        return (focused && current) ? (focused.id === current.id) : true;
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (LauncherService.launcherVisible && isCurrentMonitor) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-launcher"

    // Maintient la fenêtre active pendant l'animation de fermeture
    visible: LauncherService.launcherVisible || animProgress > 0.01

    // Progression d'animation d'ouverture/fermeture style Apple.
    // Lazy loading : la fenêtre n'existe désormais que quand le service demande l'ouverture
    // (ou pendant les 300 ms de keepalive post-fermeture). Pour que le ressort d'ouverture
    // (Easing.OutBack) se voie à chaque création, la progression démarre à 0 et le binding
    // n'est établi qu'une fois le fenêtre montée (Component.onCompleted) — sinon
    // animProgress s'initialiserait directement à 1 et l'animation d'entrée serait perdue.
    property real animProgress: 0.0
    Component.onCompleted: {
        animProgress = Qt.binding(function() {
            return LauncherService.launcherVisible ? 1.0 : 0.0;
        });
    }
    Behavior on animProgress {
        NumberAnimation {
            duration: LauncherService.launcherVisible ? 220 : 160
            easing.type: LauncherService.launcherVisible ? Easing.OutBack : Easing.InQuad
            easing.overshoot: 1.12
        }
    }

    property string searchQuery: ""
    property int selectedIndex: 0
    property int selectedIndexCmd: -1

    readonly property string trimmedQuery: root.searchQuery.trim()
    readonly property string modePrefix: trimmedQuery.length > 0 ? trimmedQuery.charAt(0) : ""
    readonly property string mode: {
        if (modePrefix === ">") return "command";
        if (modePrefix === "=") return "calc";
        if (modePrefix === "@") return "window";
        if (modePrefix === ":") return "clipboard";
        return "app";
    }
    readonly property bool isCommandMode: mode === "command"
    readonly property string modeQuery: mode === "app" ? trimmedQuery : trimmedQuery.substring(1).trim()
    readonly property string commandString: isCommandMode ? modeQuery : ""

    // Calcul dynamique du Top 5 des commandes les plus fréquentes (filtrables par la saisie)
    readonly property var topCommands: LauncherService.topCommandsFor(root.commandString)

    // Liste filtrée et triée par fréquence d'utilisation (MRU) et pertinence.
    readonly property var filteredApps: LauncherService.filterApps(root.mode === "app" ? root.searchQuery : "")
    readonly property var calcResult: root.mode === "calc"
        ? LauncherService.evaluateExpression(root.modeQuery)
        : ({ ok: false, error: "" })
    readonly property var filteredWindows: root.mode === "window"
        ? LauncherService.filterWindows(Hyprland.toplevels ? Hyprland.toplevels.values : [], root.modeQuery)
        : []
    readonly property var filteredClipboard: root.mode === "clipboard"
        ? LauncherService.filterClipboard(root.modeQuery)
        : []

    onModeChanged: {
        root.selectedIndex = 0;
        root.selectedIndexCmd = -1;
        if (mode === "clipboard") {
            LauncherService.refreshClipboard();
        }
    }

    property bool isLaunching: false

    function launchSelected() {
        if (root.isLaunching) return;

        if (root.mode === "command") {
            root.isLaunching = true;
            if (root.selectedIndexCmd >= 0 && root.selectedIndexCmd < root.topCommands.length) {
                LauncherService.launchCommand(root.topCommands[root.selectedIndexCmd].command);
            } else {
                LauncherService.launchCommand(root.commandString);
            }
            return;
        }
        if (root.mode === "calc") {
            if (root.calcResult && root.calcResult.ok) {
                root.isLaunching = true;
                LauncherService.copyText(root.calcResult.formatted);
            }
            return;
        }
        if (root.mode === "window") {
            if (filteredWindows.length > 0 && selectedIndex >= 0 && selectedIndex < filteredWindows.length) {
                root.isLaunching = true;
                LauncherService.focusWindow(filteredWindows[selectedIndex]);
            }
            return;
        }
        if (root.mode === "clipboard") {
            if (filteredClipboard.length > 0 && selectedIndex >= 0 && selectedIndex < filteredClipboard.length) {
                root.isLaunching = true;
                LauncherService.copyClipboardEntry(filteredClipboard[selectedIndex].raw);
            }
            return;
        }
        if (filteredApps.length > 0 && selectedIndex >= 0 && selectedIndex < filteredApps.length) {
            root.isLaunching = true;
            LauncherService.launchApp(filteredApps[selectedIndex]);
        }
    }

    // Fonctions unifiées de navigation clavier (grille, listes et commandes shell)
    function navigateHorizontal(delta) {
        if (root.mode !== "app" || filteredApps.length === 0) return;
        root.selectedIndex = (root.selectedIndex + delta + filteredApps.length) % filteredApps.length;
        appGrid.positionViewAtIndex(root.selectedIndex, GridView.Contain);
    }

    function navigateVertical(delta) {
        if (root.mode === "command") {
            var maxCmd = root.topCommands.length - 1;
            root.selectedIndexCmd = Math.max(-1, Math.min(maxCmd, root.selectedIndexCmd + delta));
        } else if (root.mode === "window") {
            if (filteredWindows.length === 0) return;
            root.selectedIndex = (root.selectedIndex + delta + filteredWindows.length) % filteredWindows.length;
        } else if (root.mode === "clipboard") {
            if (filteredClipboard.length === 0) return;
            root.selectedIndex = (root.selectedIndex + delta + filteredClipboard.length) % filteredClipboard.length;
        } else if (root.mode === "app" && filteredApps.length > 0) {
            root.selectedIndex = Math.max(0, Math.min(filteredApps.length - 1, root.selectedIndex + (delta * 5)));
            appGrid.positionViewAtIndex(root.selectedIndex, GridView.Contain);
        }
    }

    onVisibleChanged: {
        if (visible && LauncherService.launcherVisible) {
            root.isLaunching = false;
            root.searchQuery = "";
            root.selectedIndex = 0;
            root.selectedIndexCmd = -1;
            searchInput.text = "";
            searchInput.forceActiveFocus();
        } else if (!visible) {
            root.isLaunching = false;
        }
    }

    // Fond assombri avec fondu fluide
    Rectangle {
        id: backdrop
        anchors.fill: parent
        // Voile léger : sous le seuil ignore_alpha du flou, seul le lanceur est flouté.
        color: Theme.scrim
        opacity: root.animProgress

        MouseArea {
            anchors.fill: parent
            onClicked: LauncherService.close()
        }
    }

    // Plaque de verre Verre noir (33 % de la largeur d'écran, radius-xl)
    Rectangle {
        id: dialogCard
        anchors.centerIn: parent
        width: Math.max(480, Math.round(Theme.relWidth(0.33, root.screen)))
        implicitHeight: dialogLayout.implicitHeight + Theme.spacingLg * 2
        radius: Theme.radiusXLarge
        color: Theme.glass
        clip: true

        // Lumière interne et contour spéculaire, au-dessus du contenu (z).
        Rectangle {
            z: 10
            visible: !Theme.matte
            x: dialogCard.radius; y: 1
            width: Math.max(0, dialogCard.width - dialogCard.radius * 2); height: 1
            color: Theme.sheen
        }
        GlassRim { z: 10; anchors.fill: parent; radius: dialogCard.radius }

        // Animation d'ouverture et fermeture style Apple (Spotlight / Springboard)
        scale: 0.92 + (0.08 * root.animProgress)
        opacity: Math.min(1.0, root.animProgress * 1.25)
        transformOrigin: Item.Center

        // Événements clavier globaux
        Keys.onEscapePressed: function(event) {
            LauncherService.close();
            event.accepted = true;
        }
        Keys.onLeftPressed: function(event) {
            if (root.mode === "app") {
                root.navigateHorizontal(-1);
                event.accepted = true;
            }
        }
        Keys.onRightPressed: function(event) {
            if (root.mode === "app") {
                root.navigateHorizontal(1);
                event.accepted = true;
            }
        }
        Keys.onTabPressed: function(event) {
            if (root.mode === "app") root.navigateHorizontal(1);
            else root.navigateVertical(1);
            event.accepted = true;
        }
        Keys.onBacktabPressed: function(event) {
            if (root.mode === "app") root.navigateHorizontal(-1);
            else root.navigateVertical(-1);
            event.accepted = true;
        }

        ColumnLayout {
            id: dialogLayout
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Theme.spacingLg
            }
            spacing: Theme.spacingLg

            // ==========================================
            // 1. BARRE DE RECHERCHE (Faint Glass & Loupe Glacier Blue)
            // ==========================================
            Rectangle {
                Layout.fillWidth: true
                height: 46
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

                        onTextChanged: {
                            root.isLaunching = false;
                            root.searchQuery = text;
                            root.selectedIndex = 0;
                            if (root.isCommandMode) {
                                root.selectedIndexCmd = -1;
                            }
                        }

                        onAccepted: root.launchSelected()

                        Keys.onUpPressed: function(event) {
                            root.navigateVertical(-1);
                            event.accepted = true;
                        }

                        Keys.onDownPressed: function(event) {
                            root.navigateVertical(1);
                            event.accepted = true;
                        }
                    }

                    // Bouton effacer la recherche
                    Rectangle {
                        visible: searchInput.text !== ""
                        width: 22
                        height: 22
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
                            onClicked: {
                                searchInput.text = "";
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // ==========================================
            // 2. MODE COMMANDE TERMINAL (PRÉFIXE '>')
            // ==========================================
            Rectangle {
                id: commandCard
                visible: root.isCommandMode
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
                                text: "󰆍"
                            }
                        }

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

                        // Badge Touche Entrée
                        Rectangle {
                            height: 24
                            implicitWidth: enterRow.implicitWidth + Theme.spacingSm * 2
                            radius: Theme.radiusSmall
                            color: Theme.hover
                            border.color: Theme.fillSubtleEdge
                            border.width: 1

                            RowLayout {
                                id: enterRow
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.accent
                                    text: "󰌑"
                                }

                                Text {
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeTiny
                                    font.bold: true
                                    color: Theme.textPrimary
                                    text: "Entrée"
                                }
                            }
                        }
                    }

                    // Boîte de prévisualisation du prompt terminal
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 44
                        radius: Theme.radiusSmall
                        color: Theme.ground
                        border.color: (root.selectedIndexCmd === -1 || promptMouse.containsMouse) ? Theme.withAlpha(Theme.accent, 0.55) : Theme.fillSubtleEdge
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
                                color: root.commandString !== "" ? Theme.textPrimary : Theme.textDisabled
                                text: root.commandString !== "" ? root.commandString : "echo \"Bonjour monde\""
                                elide: Text.ElideMiddle
                            }
                        }

                        MouseArea {
                            id: promptMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.selectedIndexCmd = -1;
                                root.launchSelected();
                            }
                        }
                    }

                    // ==========================================
                    // HISTORIQUE DES COMMANDES (TOP 5)
                    // ==========================================
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingXs
                        visible: root.topCommands.length > 0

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
                            model: root.topCommands

                            delegate: Rectangle {
                                id: historyItem
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                height: 34
                                radius: height / 2
                                color: Theme.fillSubtle
                                border.color: Theme.fillSubtleEdge
                                border.width: (root.selectedIndexCmd === index || itemMouse.containsMouse) ? 0 : 1

                                // Commande choisie : lentille de verre.
                                SelectionLens {
                                    anchors.fill: parent
                                    shown: root.selectedIndexCmd === historyItem.index || itemMouse.containsMouse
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
                                        color: (root.selectedIndexCmd === index || itemMouse.containsMouse) ? Theme.accent : Theme.textDisabled
                                        text: "󰘳"
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: (root.selectedIndexCmd === index || itemMouse.containsMouse) ? Theme.textPrimary : Theme.textSecondary
                                        text: modelData.command
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        height: 18
                                        implicitWidth: countTxt.implicitWidth + 10
                                        radius: 9
                                        color: Theme.hover

                                        Text {
                                            id: countTxt
                                            anchors.centerIn: parent
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeTiny
                                            color: Theme.textDisabled
                                            text: modelData.count + "x"
                                        }
                                    }
                                }

                                MouseArea {
                                    id: itemMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: LauncherService.launchCommand(modelData.command)
                                }
                            }
                        }
                    }
                }
            }

            // ==========================================
            // 3. CALCULATRICE (=), SAUT FENÊTRES (@) & PRESSE-PAPIERS (:)
            // ==========================================
            LauncherCalcCard {
                visible: root.mode === "calc"
                expression: root.modeQuery
                result: root.calcResult
            }

            LauncherWindowList {
                visible: root.mode === "window"
                windows: root.filteredWindows
                selectedIndex: root.selectedIndex
                targetScreen: root.screen
                onSelectWindow: function(idx) { root.selectedIndex = idx; }
                onActivateWindow: function(winEntry) {
                    root.isLaunching = true;
                    LauncherService.focusWindow(winEntry);
                }
            }

            LauncherClipboardList {
                visible: root.mode === "clipboard"
                entries: root.filteredClipboard
                selectedIndex: root.selectedIndex
                loading: LauncherService.clipboardLoading
                targetScreen: root.screen
                onSelectEntry: function(idx) { root.selectedIndex = idx; }
                onCopyEntry: function(entry) {
                    root.isLaunching = true;
                    LauncherService.copyClipboardEntry(entry.raw);
                }
                onDeleteEntry: function(entry) {
                    LauncherService.deleteClipboardEntry(entry.raw);
                    if (root.selectedIndex >= root.filteredClipboard.length && root.filteredClipboard.length > 0) {
                        root.selectedIndex = root.filteredClipboard.length - 1;
                    }
                }
            }

            // ==========================================
            // 4. GRILLE D'APPLICATIONS (5 COLONNES, ANTI-CLIPPING & CENTRAGE DYNAMIQUE)
            // ==========================================
            Item {
                id: gridContainer
                visible: root.mode === "app"
                Layout.fillWidth: true
                implicitHeight: Math.min(Math.round(Theme.relHeight(0.55, root.screen)), Math.max(140, Math.ceil(Math.min(10, root.filteredApps.length) / 5.0) * 140))
                clip: true

                // État vide
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: root.filteredApps.length === 0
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
                    visible: root.filteredApps.length > 0
                    model: root.filteredApps

                    // Marges de sécurité latérales évitant tout rognage de bordure lors du grossissement / sélection
                    readonly property int sidePadding: 8
                    readonly property int availableWidth: Math.max(100, gridContainer.width - (sidePadding * 2))
                    readonly property int defaultCellWidth: Math.floor(availableWidth / 5)

                    // Centrage dynamique si moins de 5 éléments
                    width: root.filteredApps.length < 5 ? (root.filteredApps.length * defaultCellWidth) : (defaultCellWidth * 5)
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
                            color: appMouse.containsMouse && !isSelected ? Theme.hover : "transparent"
                            scale: (appMouse.containsMouse || isSelected) ? 1.04 : 1.0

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
                                    width: 52
                                    height: 52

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
                                        color: isSelected ? Theme.withAlpha(Theme.accent, 0.18) : Theme.fillSubtle
                                        border.color: isSelected ? Theme.withAlpha(Theme.accent, 0.45) : Theme.fillSubtleEdge
                                        border.width: 1

                                        Text {
                                            anchors.centerIn: parent
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: Math.round(Theme.fontSizeTitle * 1.6)
                                            color: isSelected ? Theme.accent : Theme.textSecondary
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
                                    text: delegateRoot.modelData.name || "App"
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    opacity: (isSelected || appMouse.containsMouse) ? 1.0 : 0.0

                                    Behavior on opacity { NumberAnimation { duration: Theme.animDurationFast } }
                                }
                            }

                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.selectedIndex = delegateRoot.index;
                                    LauncherService.launchApp(delegateRoot.modelData);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
