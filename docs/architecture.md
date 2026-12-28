# Architecture

Organisation du code, choix techniques, données enregistrées, sécurité et performances. Pour l'installation et les raccourcis, voir le [README](../README.md).

## Vue d'ensemble

Le bureau a trois couches :

1. **Hyprland, configuré en Lua** : raccourcis, programmes, écrans, règles de fenêtres et de calques.
2. **Des services Quickshell** : des singletons QML qui parlent au système (PipeWire, UPower, NetworkManager, BlueZ, D-Bus, `/proc`, `/sys`) et gardent l'état du shell.
3. **Des fenêtres Quickshell** : la barre, permanente sur chaque écran, et des fenêtres créées à la demande. Elles lisent les services et n'ont pas d'état propre à conserver.

```mermaid
graph TD
    subgraph HYPR["Hyprland (Lua) et UWSM"]
        HL["hyprland.lua"] --> BINDS["binds.lua"]
        HL --> PROG["programs.lua"]
        HL --> MON["monitors.lua"]
        HL --> AGENT["agent-ws.lua (facultatif)"]
    end

    subgraph QS["Quickshell (shell.qml)"]
        BW["BarWindow, une par écran"]
        BW --> PP["Popups de la barre (LazyPopup)"]
        LW["LauncherWindow"]
        NC["NotificationCenter"]
        NT["NotificationToastWindow"]
        OSD["OsdWindow"]
    end

    subgraph SERVICES["Services (singletons)"]
        LS["LauncherService"]
        NS["NotificationService"]
        CS["CaffeineService"]
        OS["OsdService"]
        SM["SystemMetricsService, BacklightService"]
        SH["AudioService, BatteryService, ClipboardService, AgentWsService, Programs"]
        SS["SessionService, IdleService, ScreenService"]
        WS["WallpaperService, Theme"]
    end

    PROG -->|démarre| QS
    BINDS -->|raccourcis globaux Hyprland| LS
    BINDS --> NS
    BINDS --> CS
    LW <--> LS
    NC <--> NS
    NT <--> NS
    OSD <--> OS
    BW <--> SM
    BW <--> SH
    PP --> SS
    QS --> WS
```

Hors périmètre : l'ancienne syntaxe `.conf` de Hyprland, les sessions X11, et les démons que Quickshell remplace (Waybar, SwayNC, wlogout, rofi).

## Arborescence

```text
.
├── setup.sh               Installateur Arch Linux
├── install/               Étapes, bibliothèque et catalogues de paquets
├── docs/                  Documentation technique
├── site/                  Site GitHub Pages
├── tests/                 Tests JavaScript (node --test) et Lua
├── .github/               CI, contrôle du site et de QML
├── .bashrc                Shell interactif
└── .config/
    ├── hypr/              Hyprland, hypridle, hyprlock, hyprpaper, fonds d'écran et scripts
    ├── quickshell/
    │   ├── shell.qml      Point d'entrée : crée la barre et les fenêtres à la demande
    │   ├── theme/         Couleurs, polices, rayons, proportions et durées
    │   ├── components/    Composants visuels et fonctions partagés
    │   ├── services/      Audio, batterie, presse-papiers, agent IA et lancement de programmes
    │   ├── bar/           Barre, modules, popups, métriques et luminosité
    │   ├── launcher/      Lanceur
    │   ├── notifications/ Serveur de notifications, centre de contrôle et toasts
    │   ├── osd/           Pastille de volume, de micro et de luminosité
    │   ├── session/       Actions de session, inactivité, alerte de batterie, écran cible
    │   ├── caffeine/      Mode Caféine
    │   └── wallpaper/     Fonds d'écran, accent et thème Noir mat
    ├── kitty/             Terminal
    ├── starship.toml      Invite de commandes
    ├── uwsm/              Variables d'environnement de la session
    └── xdg-desktop-portal/ Choix du sélecteur de fichiers
```

Le détail de chaque dossier est dans son document : [Hyprland](../.config/hypr/README.md), [barre](quickshell-bar.md), [lanceur](quickshell-launcher.md), [notifications](quickshell-notifications.md), [session](quickshell-session.md), [design](quickshell-verre-noir.md), [Bash](bash.md) et [installation](../install/README.md).

## Choix techniques

| Outil | Version minimale | Raison |
|:---|:---|:---|
| Hyprland | 0.57 | Compositeur Wayland dynamique, configuration en Lua |
| Quickshell | 0.3.2 | Barre, notifications, lanceur et OSD dans un seul processus, avec accès direct aux protocoles Wayland |
| UWSM | 0.20 | Chaque application et chaque service dans sa propre unité systemd |
| PipeWire, WirePlumber | 1.0 | Volume suivi par événements, sans interrogation périodique |
| UPower | | Niveau, autonomie et puissance de la batterie par D-Bus |

## Données enregistrées

Tout est local, sous `$XDG_STATE_HOME/quickshell/by-shell/<id>/` :

| Fichier | Contenu |
|:---|:---|
| `launcher_history.json` | Nombre de lancements par application, pour le tri du lanceur |
| `cmd_history.json` | 100 dernières commandes du mode `>`, avec leur fréquence |
| `appearance.json` | Fond d'écran, Thème assorti et Noir mat |
| `notifications.json` | État de Ne pas déranger |
| `scratchpad.txt` | Bloc-notes |

L'historique du presse-papiers appartient à cliphist (`$XDG_CACHE_HOME/cliphist`). Celui des notifications reste en mémoire.

## Processus et session

- Les applications sont lancées par `scripts/launch-app.sh`, chacune dans sa propre unité systemd. Il appelle `systemd-run` avec les réglages de `uwsm app`, sans le démarrage de Python qui ajoute environ 100 ms.
- `programs.lua` démarre Quickshell, hyprsunset (s'il est installé) et la surveillance du presse-papiers comme services utilisateur. `hypridle`, `hyprpaper`, `hyprpolkitagent` et les agents de hdg-bluetooth et hdg-disk ont leur propre unité, activée par l'installateur.
- Les raccourcis du shell passent par le protocole `hyprland_global_shortcuts_v1` : aucun processus n'est lancé. L'IPC (`quickshell ipc call`) reste disponible pour les scripts.
- Un programme facultatif absent est signalé par une notification au moment de l'appel, par le même script.

## Sécurité

1. **Verrouillage avant la veille.** `inhibit_sleep = 3` dans `hypridle.conf` retarde la suspension jusqu'à ce que hyprlock soit effectivement affiché.
2. **Presse-papiers.** Il peut contenir des mots de passe : l'historique est effacé à chaque verrouillage et à chaque ouverture de session. Le contenu copié passe par l'entrée standard des commandes, jamais par leurs arguments, que tout compte de la machine peut lire dans `/proc`.
3. **Textes venus d'ailleurs.** Titres de médias et de fenêtres, notifications et noms d'applications sont affichés en `Text.PlainText`. Le HTML n'est jamais interprété, et aucune image distante n'est chargée par ce biais.
4. **Partage d'écran.** Les gestionnaires de mots de passe en sont exclus (`no_screen_share`).
5. **Scripts.** `set -euo pipefail`, ShellCheck, et aucun chemin personnel écrit en dur.

### Fenêtres de l'agent IA

Avec [agent-ws](https://github.com/hdg-zero/agent-ws), facultatif, un agent affiche ses fenêtres dans la session depuis un autre compte Linux. Une fenêtre peut imiter une demande de mot de passe : celles de l'agent ont donc une bordure de 3 px, `rgb(e2bd8f)`. Les autres n'en ont pas.

- **Reconnaissance.** À l'ouverture d'une fenêtre, `agent-ws.lua` lit le propriétaire du processus dans `/proc/<pid>/status`. Le titre et la classe sont choisis par l'application et ne prouvent rien. Hyprland 0.57 n'a pas de règle sur le contexte de sécurité Wayland.
- **Fenêtres marquées.** Toutes celles d'un compte autre que le compte principal et root. `AGENT_UID` seul ne suffit pas, car root dans le conteneur a un UID subordonné sur l'hôte. Une fenêtre Wayland dont le processus est introuvable est aussi marquée : un programme peut transmettre sa connexion à un autre, puis se terminer.
- **Terminal d'agent-ws.** Celui de `agent-ws terminal` appartient au compte principal. Il est reconnu à sa classe `agent-ws`.
- **Terminal déjà ouvert.** Avec `agent-ia-enter` ou `ai`, la fenêtre appartient aussi au compte principal, et Hyprland n'est pas prévenu. Une fois par seconde et à chaque changement de fenêtre, `agent-ws.lua` cherche un processus de l'agent parmi les descendants de la fenêtre active, celle qui reçoit le clavier. La marque est retirée à la fin de la session.
- **Barre.** `AgentWsService.qml` lit `agent-ws status --json` au survol de l'icône, sans lecture périodique. `agent-stop` s'ouvre dans un terminal, car il appelle `sudo`.
- **Limites.** La bordure disparaît en plein écran, que l'agent peut demander. Les fenêtres X11 déclarent elles-mêmes leur PID, mais l'agent n'a pas accès à X11. Un PID libéré puis réattribué au compte principal tromperait la vérification. L'absence de bordure n'est donc pas une preuve.

## Robustesse

- `MonitorRecovery.qml` recharge la configuration de Hyprland quand le dernier écran actif disparaît.
- Les notifications sans titre ni corps sont rejetées à la réception.
- Les icônes sont cherchées par chemin, nom, nom sans préfixe inversé, puis alias. À défaut, un glyphe Nerd Font les remplace (`IconResolver.js`).
- `check-dependencies.sh` vérifie les programmes, les services et les polices, et retourne 1 s'il manque un élément obligatoire.

## Performances

- **Fenêtres à la demande.** Seule la barre existe en permanence. Le lanceur, le centre de contrôle, les toasts et l'OSD sont créés à l'ouverture et détruits à la fermeture.
- **Popups.** Détruites à la fermeture, sauf celles du tray et des fenêtres ouvertes, souvent survolées : elles sont conservées après leur première ouverture.
- **Pas d'interrogation quand un événement existe.** Audio, batterie, réseau, Bluetooth, bureaux et fenêtres sont suivis par événements. L'horloge avance à la minute.
- **Une seule minuterie de métriques.** CPU, RAM et débit sont lus toutes les 3 s (1,5 s avec la popup réseau ouverte), et la luminosité toutes les 15 s. Tout s'arrête pendant l'inactivité (`IdleService.qml`).
- **Listes stables.** `ScriptModel` et les modèles natifs ne recréent que les lignes qui changent. L'historique des notifications est limité à 100 entrées.
- **Fichiers lus en asynchrone.** `FileView` avec `preload: true`, nécessaire pour que `reload()` lance la lecture.

Pour mesurer une session réelle, voir [Mesurer la session](diagnostic-lags.md).

## Contrôles

La CI lance ShellCheck, luacheck, qmllint (dans un conteneur Arch Linux) et les tests. En local :

```bash
node --test tests/*.test.cjs
for f in tests/*.test.lua; do lua5.4 "$f"; done
shellcheck -x setup.sh install/lib.sh install/steps/*.sh .bashrc .config/hypr/scripts/*.sh .github/scripts/*.sh
luacheck .config/hypr/
.github/scripts/qmllint.sh
```
