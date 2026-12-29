pragma Singleton
import QtQuick

QtObject {
    property var currentPopup: null
    // Fenêtre des toasts tant qu'elle existe : les popups de survol ne s'ouvrent pas par-dessus.
    property var toastWindow: null

    function registerPopup(popup) {
        var previous = currentPopup;
        currentPopup = popup;
        if (previous && previous !== popup) previous.close();
    }
    function unregisterPopup(popup) {
        if (currentPopup === popup) currentPopup = null;
    }
    function unregisterToasts(window) {
        if (toastWindow === window) toastWindow = null;
    }
}
