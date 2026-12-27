# Session

Actions de session, inactivité, alerte de batterie et choix de l'écran, dans `.config/quickshell/session/`. Le mode Caféine est dans `.config/quickshell/caffeine/`.

| Fichier | Rôle |
|:---|:---|
| `SessionService.qml` | Verrouiller, suspendre, déconnecter, redémarrer, éteindre |
| `IdleService.qml` | Signale l'inactivité, pour suspendre les lectures périodiques |
| `BatteryAlert.qml` | Notification à 20 % et alerte critique à 10 % |
| `ScreenService.qml` | Écran sur lequel s'ouvrent les fenêtres du shell |
| `MonitorRecovery.qml` | Recharge la configuration des écrans quand plus aucun n'est actif |

## Actions

| Action | Commande |
|:---|:---|
| Verrouiller | `loginctl lock-session`, que hypridle traduit par hyprlock |
| Suspendre | `systemctl suspend` ; hypridle verrouille avant |
| Déconnecter | `uwsm stop` |
| Redémarrer | `systemctl reboot` |
| Éteindre | `systemctl poweroff` |

Elles sont accessibles par le menu énergie de la barre et par l'IPC. Le centre de contrôle propose aussi Verrouiller et Éteindre, et <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>L</kbd> verrouille.

## Inactivité

`hypridle.conf` règle les délais :

| Délai | Effet |
|---:|:---|
| 2 min 30 | Écran atténué à 10 % (`idle-dim.sh`), rétroéclairage du clavier éteint |
| 5 min | Verrouillage |
| 5 min 30 | Écran éteint |
| 15 min | Suspension, sur batterie |
| 60 min | Suspension, sur secteur ou si le PC a été débranché après 15 min |

`IdleService.qml` considère la session inactive à partir de 145 s, juste avant l'atténuation.

## Mode Caféine

Il empêche l'atténuation, le verrouillage automatique et la suspension. Il s'active par la barre, le centre de contrôle ou <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>C</kbd>. Deux inhibiteurs sont posés : un inhibiteur Wayland sur la barre, et `systemd-inhibit`, qui agit aussi quand une fenêtre en plein écran masque la barre. L'état survit au rechargement du shell, pas à la fin de la session.

## Alerte de batterie

Une seule notification par seuil pendant une même décharge. Elle se réarme quand la batterie n'est plus en décharge. Sans batterie, rien ne s'affiche.

## IPC

```bash
quickshell ipc call session lock       # ou suspend, logout, reboot, shutdown
quickshell ipc call caffeine toggle    # ou enable, disable, status
```
