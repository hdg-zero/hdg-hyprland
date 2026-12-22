import QtQuick
// LazyPopup : Loader à instanciation paresseuse pour les popups flottantes de la barre.
//
// Rôle (optimisation mémoire) :
//   1. La popup (PopupWindow + surface Wayland + contexts GPU) n'existe PAS au démarrage ;
//      elle n'est instanciée qu'à la demande (survol 140 ms ou clic).
//   2. À la fermeture, dès que l'animation de sortie est terminée (ModulePopup.fullyClosed),
//      active=false détruit l'objet, sa surface Wayland et ses textures.
//   3. Les délais anti-spam de survol (140 ms ouverture / 320 ms fermeture) sont préservés
//      à l'identique — ils vivent ici, à l'extérieur de la popup, car le module de la barre
//      doit déclencher l'instanciation AVANT que la popup n'existe.
//
// Usage dans un module (remplace l'instanciation statique) :
//   LazyPopup {
//       targetWindow: root.parentWindow
//       anchor: root                // l'item de la barre (doit exposer isHovered)
//       popupComponent: CpuPopup {} // déclarée inline pour la liaison des propriétés
//   }
//   ... et dans les handlers du module :
//       onClicked: cpuLazy.toggle()
//       onRightClicked: cpuLazy.toggle()
Loader {
    id: loaderRoot

    /** Composant popup à instancier (CpuPopup, MemoryPopup, ...). */
    property Component popupComponent
    /** Fenêtre parente (PanelWindow de la barre) passée à la popup. */
    property var targetWindow: null
    /** Item d'ancrage du survol : le module de la barre (doit exposer isHovered). */
    property var anchor: null
    /** Ouvrir au survol prolongé (défaut : oui, comme avant le lazy loading). */
    property bool openOnHover: true
    /**
     * Garder la popup instanciée après sa première ouverture (fermeture = simple démappage,
     * le contexte GPU reste). Pour les popups survolées souvent (audit perf §3).
     */
    property bool keepAlive: false
    property bool loadedOnce: false

    // État interne : demande d'instanciation en cours (survol validé ou clic).
    property bool hoverRequested: false
    property bool clickRequested: false

    active: hoverRequested || clickRequested || (keepAlive && loadedOnce)
    sourceComponent: popupComponent

    /** Popup instanciée (ModulePopup), ou null. */
    readonly property var popup: item

    /** État de survol de l'item d'ancrage (module de la barre). */
    readonly property bool anchorHovered: anchor ? anchor.isHovered : false

    // Transitions de survol du module : déclenchent l'instanciation (140 ms) ou la
    // temporisation de fermeture (320 ms), exactement comme les anciens timers de ModulePopup.
    onAnchorHoveredChanged: {
        if (anchorHovered) {
            closeDelay.stop();
            if (openOnHover && !clickRequested) {
                hoverDelay.restart();
            }
        } else {
            hoverDelay.stop();
            scheduleCloseIfIdle();
        }
    }

    /** Bascule ouverte/fermée — point d'entrée des clics du module. */
    function toggle() {
        hoverDelay.stop();
        closeDelay.stop();
        if (popup && popup.isOpen && clickRequested) {
            popup.close();
        } else {
            clickRequested = true;
            if (popup) {
                popup.pinned = true;
                popup.open();
            }
        }
    }

    function close() {
        hoverDelay.stop();
        closeDelay.stop();
        if (popup) popup.close();
        else { hoverRequested = false; clickRequested = false; }
    }

    /**
     * Réconcilie l'état du curseur avec la temporisation de fermeture : démarre le délai de
     * 320 ms si ni l'ancre ni la popup ne sont survolées, l'arrête sinon.
     * Une popup épinglée par clic reste ouverte jusqu'à une fermeture explicite.
     */
    function scheduleCloseIfIdle() {
        if (!hoverRequested && !clickRequested) return;
        if (clickRequested) { closeDelay.stop(); return; }
        if (!anchorHovered && !(popup && popup.isHovered)) {
            closeDelay.restart();
        } else {
            closeDelay.stop();
        }
    }

    // Câblage de la popup fraîchement instanciée puis ouverture immédiate.
    onLoaded: {
        if (keepAlive) loadedOnce = true;
        if (popup) {
            if (!popup.barWindow) popup.barWindow = loaderRoot.targetWindow;
            if (!popup.anchorItem) popup.anchorItem = loaderRoot.anchor;
            popup.pinned = clickRequested;
            popup.open();
        }
        scheduleCloseIfIdle();
    }

    // Suivi du survol de la popup elle-même : tant que le curseur est dedans, on reste ouvert.
    Connections {
        target: loaderRoot.popup
        ignoreUnknownSignals: true

        function onIsHoveredChanged() {
            loaderRoot.scheduleCloseIfIdle();
        }

        // Fin de l'animation de sortie de la popup : destruction immédiate (lazy destroy).
        function onFullyClosed() {
            loaderRoot.clickRequested = false;
            loaderRoot.hoverRequested = false;
            // NB : Ne JAMAIS assigner active=false de façon impérative car cela brise le binding QML !
            // La mise à 0 de clickRequested et hoverRequested réévalue active automatiquement.
            hoverDelay.stop();
            closeDelay.stop();
        }
    }

    // Délai anti-ouverture accidentelle (identique à l'ancien ModulePopup : 140 ms).
    Timer {
        id: hoverDelay
        interval: 140
        repeat: false
        onTriggered: {
            if (loaderRoot.anchorHovered) {
                loaderRoot.hoverRequested = true;
                if (loaderRoot.popup) {
                    loaderRoot.popup.pinned = loaderRoot.clickRequested;
                    loaderRoot.popup.open();
                }
            }
        }
    }

    // Délai de grâce pour atteindre la popup (identique à l'ancien ModulePopup : 320 ms).
    Timer {
        id: closeDelay
        interval: 320
        repeat: false
        onTriggered: {
            // On ne referme que si le curseur n'est ni sur le module ni dans la popup.
            if (!loaderRoot.clickRequested && !(loaderRoot.popup && loaderRoot.popup.isHovered) && !loaderRoot.anchorHovered) {
                if (loaderRoot.popup) {
                    loaderRoot.popup.close();  // anime puis émet fullyClosed
                }
            }
        }
    }
}
