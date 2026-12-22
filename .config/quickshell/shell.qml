pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "./bar"
import "./notifications"
import "./session"
import "./launcher"
import "./osd"

ShellRoot {
    id: root

    // Maintien en vie du lanceur après fermeture : laisse l'animation de sortie (160 ms)
    // se jouer avant que le Loader ne détruise la fenêtre et sa surface Wayland.
    property bool launcherKeepAlive: false
    property bool osdKeepAlive: false

    Timer {
        id: launcherKeepAliveTimer
        interval: 300
        onTriggered: root.launcherKeepAlive = false
    }

    Timer {
        id: osdKeepAliveTimer
        interval: 250
        onTriggered: root.osdKeepAlive = false
    }

    Connections {
        target: LauncherService
        function onLauncherVisibleChanged() {
            if (!LauncherService.launcherVisible) {
                root.launcherKeepAlive = true;
                launcherKeepAliveTimer.restart();
            } else {
                launcherKeepAliveTimer.stop();
                root.launcherKeepAlive = false;
            }
        }
    }

    Connections {
        target: OsdService
        function onVisibleChanged() {
            if (!OsdService.visible) {
                root.osdKeepAlive = true;
                osdKeepAliveTimer.restart();
            } else {
                osdKeepAliveTimer.stop();
                root.osdKeepAlive = false;
            }
        }
    }

    // Alerte de batterie faible (une seule instance, quel que soit le nombre d'écrans).
    BatteryAlert {}

    // Réactive l'écran interne si plus aucun écran n'est actif.
    MonitorRecovery {}

    // La barre d'état reste permanente : surface visible en continu, une destruction/
    // recréation n'amortirait rien et ferait scintiller les écrans à chaque reload.
    Variants {
        model: Quickshell.screens

        BarWindow {
            required property var modelData
            targetScreen: modelData
        }
    }

    // ---- Fenêtres secondaires paresseuses -------------------------------------------
    // Chaque fenêtre (surface Wayland + contexts GPU) n'est instanciée que lorsque son
    // service l'exige, sur l'écran actif à l'ouverture, puis détruite (economie RAM/GPU au repos : le shell
    // au démarrage ne crée qu'une seule surface par écran, la barre).

    // Lanceur : monté tant que demandé + 300 ms après fermeture (anim de sortie 160 ms).
    Variants {
        model: Quickshell.screens

        Loader {
            id: launcherLoader
            required property var modelData
            active: (LauncherService.launcherVisible || root.launcherKeepAlive) && ScreenService.isTarget(modelData, LauncherService.screenName)

            sourceComponent: LauncherWindow {
                targetScreen: launcherLoader.modelData
            }
        }
    }

    // Centre de contrôle & notifications.
    Variants {
        model: Quickshell.screens

        Loader {
            id: centerLoader
            required property var modelData
            active: NotificationService.panelVisible && ScreenService.isTarget(modelData, NotificationService.panelScreenName)
            sourceComponent: NotificationCenter {
                targetScreen: centerLoader.modelData
            }
        }
    }

    // Toasts de notification (fenêtre existante tant qu'un toast est affiché).
    Variants {
        model: Quickshell.screens

        Loader {
            id: toastLoader
            required property var modelData
            active: NotificationService.activeToasts.length > 0
                && ScreenService.isTarget(modelData, NotificationService.toastScreenName)
            sourceComponent: NotificationToastWindow {
                targetScreen: toastLoader.modelData
            }
        }
    }

    // OSD flottant paresseux (monté uniquement pendant l'affichage + anim de sortie).
    Variants {
        model: Quickshell.screens

        Loader {
            id: osdLoader
            required property var modelData
            active: (OsdService.visible || root.osdKeepAlive) && ScreenService.isTarget(modelData, OsdService.screenName)
            sourceComponent: OsdWindow {
                targetScreen: osdLoader.modelData
            }
        }
    }
}
