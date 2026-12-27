# Configuration Hyprland

Configuration Lua de la session, pour Hyprland 0.57 et suivants, lancée par UWSM.

| Fichier | Rôle |
|:---|:---|
| `hyprland.lua` | Point d'entrée : options, animations, règles de fenêtres et de calques |
| `binds.lua` | Raccourcis, souris, touches multimédia et gestes du touchpad |
| `programs.lua` | Applications des raccourcis et programmes lancés à l'ouverture de la session |
| `monitors.lua` | Déclaration des écrans à partir du profil |
| `profiles/default.lua` | Profil générique : mode préféré, échelle automatique, 8 bits |
| `profiles/local.lua` | Profil de la machine, ignoré par Git ; modèle dans `local.lua.example` |
| `launch.lua` | Commande de lancement d'une application, pour les raccourcis |
| `agent-ws.lua` | Raccourci et bordure pour [agent-ws](https://github.com/hdg-zero/agent-ws) ; ne déclare rien s'il est absent |
| `hypridle.conf` | Atténuation, verrouillage, extinction de l'écran et veille ([délais](../../docs/quickshell-session.md#inactivité)) |
| `hyprlock.conf` | Écran de verrouillage |
| `hyprpaper.conf` | Fond d'écran de départ |
| `picture/` | Fonds d'écran |
| `scripts/idle-dim.sh` | Atténue l'écran, puis rétablit la luminosité, sans jamais l'éclaircir |
| `scripts/launch-app.sh` | Lance une application dans sa propre unité systemd, ou signale son absence |
| `scripts/check-dependencies.sh` | Vérifie programmes, services et polices |
| `scripts/measure-session.sh` | Mesure l'allumage, la mémoire et la réactivité ([mode d'emploi](../../docs/diagnostic-lags.md)) |

Les variables d'environnement de la session sont dans `../uwsm/`.

## Programmes

Un raccourci vers un programme absent affiche « Dépendance manquante » au lieu de ne rien faire. Le terminal est aussi déclaré dans `../quickshell/services/Programs.qml` : changer les deux, un test vérifie qu'ils sont identiques.

## Écrans

```bash
cp profiles/local.lua.example profiles/local.lua
hyprctl monitors all
```

`monitors.lua` charge `profiles/local.lua`, sinon `profiles/default.lua`. Les écrans connus sont déclarés avant la règle générale (`output = ""`), qui s'applique à tous les autres. Les sorties externes restent en 8 bits par défaut, plus fiable derrière un dock USB-C (MST).

## Vérifier

```bash
scripts/check-dependencies.sh
hyprctl reload
hyprctl configerrors
hyprctl deprecated-config
```

Hyprland recharge la configuration dès qu'un fichier est enregistré.

Documentation officielle : [raccourcis](https://wiki.hypr.land/configuring/core/binds/), [écrans](https://wiki.hypr.land/configuring/core/monitors/), [hypridle](https://wiki.hypr.land/hypr-ecosystem/user/hypridle/).
