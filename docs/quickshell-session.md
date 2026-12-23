# 🚪 Session Quickshell (`hdg-quickshell-session`)

Documentation du module de session développé sous **[Quickshell](https://quickshell.org/) v0.3.2+** pour l'environnement **Hyprland 0.57+ / Wayland**.

---

## 🎯 1. Vision & Architecture

Le module réside dans `.config/quickshell/session/`. Il ne possède plus de fenêtre propre : l'ancien menu plein écran (`SessionWindow.qml`, raccourci <kbd>SUPER</kbd> + <kbd>M</kbd>) a été supprimé. Les actions de session passent par :
- **Le menu énergie de la barre** (`PowerButton` + `PowerPopup`) : clic gauche ou droit sur ⏻ pour les cinq actions.
- **La barre d'actions du centre de contrôle** : boutons Verrouiller et Éteindre.
- **L'IPC Quickshell**, pour les scripts et les raccourcis Hyprland.

Le module fournit aussi l'**alerte de batterie faible**, instanciée une seule fois dans `shell.qml`.

---

## 🏛️ 2. Arborescence du Module `session/`

```
.config/quickshell/session/
├── SessionService.qml       # Singleton d'actions système et IpcHandler
├── IdleService.qml          # Inactivité de la session (IdleMonitor), utilisée par les lectures périodiques
├── ScreenService.qml        # Écran sur lequel s'ouvrent les fenêtres du shell
├── MonitorRecovery.qml      # Relance la configuration des écrans quand plus aucun n'est actif
├── BatteryAlert.qml         # Alerte batterie faible (20 %) et critique (10 %) via UPower
└── qmldir                   # Déclaration de module
```

---

## ⚙️ 3. Actions Système (`SessionService.qml`)

| Action | Commande exécutée |
|:---|:---|
| Verrouiller | `loginctl lock-session` (hypridle lance hyprlock) |
| Veille | `systemctl suspend` (`hypridle.conf` verrouille via `before_sleep_cmd` et `inhibit_sleep = 3`) |
| Déconnexion | `uwsm stop` |
| Redémarrer | `systemctl reboot` |
| Éteindre | `systemctl poweroff` |

Le raccourci <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>L</kbd> verrouille aussi la session directement depuis `binds.lua`.

---

## 🔌 4. Interface IPC

```bash
quickshell ipc call session lock
quickshell ipc call session suspend
quickshell ipc call session logout
quickshell ipc call session reboot
quickshell ipc call session shutdown
```

---

## 🔋 5. Alerte Batterie (`BatteryAlert.qml`)

- Lit `UPower.displayDevice` et réagit à chaque changement de pourcentage ou d'état.
- Envoie une notification `normal` à 20 % et `critical` à 10 %, une seule fois par seuil pendant une même décharge (`notify-send -a Batterie`).
- Se réarme dès que la batterie ne se décharge plus. Rien ne s'affiche sur une machine sans batterie.
