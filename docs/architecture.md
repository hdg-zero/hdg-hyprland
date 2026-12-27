# Architecture de hdg-hyprland

Ce document regroupe la partie technique qui figurait auparavant dans le [README](../README.md) : organisation du code, données persistées, choix techniques, sécurité, résilience et performances.

---

## 🎯 1. Périmètre

| Domaine | Couvert (In-Scope) | Hors Périmètre (Out-of-Scope) |
|---|---|---|
| **Compositeur** | Hyprland 0.57+ avec machine de configuration Lua typée | Hyprland legacy (syntaxe `.conf` dépréciée) |
| **Gestionnaire de Session** | UWSM (systemd user slice, variables XDG, launch tracking) | Scripts de session X11, Display Managers lourds |
| **Interface & Shell** | Quickshell (Top Bar, Popups, Notifications, Session, Launcher) | Démons tiers hétérogènes (Waybar, SwayNC, Wlogout, etc.) |
| **Audio & Multimédia** | PipeWire / WirePlumber (`pw-dump`, `PwObjectTracker`), MPRIS | PulseAudio legacy / ALSA direct |
| **Affichage & Écrans** | Profils matériels Lua (`profiles/*.lua`), color depth 10-bit | Scripts bash de détection d'écrans non-déterministes |

---

## 🏛️ 2. Analyse Architecturale & Patterns

### Modèle Architectural

L'architecture repose sur une séparation stricte des responsabilités en couches découplées :
1. **Couche Déclarative Système (Hyprland Lua) :** Déclaration centralisée des raccourcis (`binds.lua`), de l'autostart sécurisé (`programs.lua`) et des profils d'affichage (`monitors.lua`).
2. **Couche Services & Singletons QML (Quickshell) :** Gestionnaires d'état réactifs (`Theme.qml`, `LauncherService.qml`, `NotificationService.qml`, `SessionService.qml`, `CaffeineService.qml`, `OsdService.qml`, `BacklightService.qml`, `SystemMetricsService.qml`, `WallpaperService.qml`, et les services partagés de `services/` : `AudioService.qml`, `BatteryService.qml`, `ClipboardService.qml`) communicant via D-Bus et IPC Quickshell.
3. **Couche UI / Vues Déclaratives (Wayland Layer-Shell Surfaces) :** Fenêtres `PanelWindow` WlrLayershell réparties dynamiquement sur chaque écran connecté (`Variants { model: Quickshell.screens }`).

```mermaid
graph TD
    subgraph HYPR["Hyprland 0.57+ & UWSM"]
        HL["hyprland.lua"] --> BINDS["binds.lua"]
        HL --> PROG["programs.lua"]
        HL --> AGENT["agent-ws.lua (facultatif)"]
        HL --> MON["monitors.lua (profiles/local.lua > default.lua)"]
    end

    subgraph QS_CORE["Quickshell ShellRoot (shell.qml)"]
        VAR["Variants (Quickshell.screens)"]
        BA["BatteryAlert.qml (instance unique)"]

        VAR --> BW["BarWindow.qml (barre permanente)"]
        VAR --> LW["LauncherWindow.qml (à la demande)"]
        VAR --> NT["NotificationToastWindow.qml (à la demande)"]
        VAR --> NC["NotificationCenter.qml (à la demande)"]
        VAR --> OSD["OsdWindow.qml (à la demande)"]
        BW --> PP["Popups LazyPopup (Power, Clipboard, Tray, Volume, Battery…)"]
    end

    subgraph QS_SERVICES["Services Réactifs & IPC"]
        LS["LauncherService (MRU + cliphist)"]
        NS["NotificationService (org.freedesktop.Notifications)"]
        OS["OsdService (Volume, Micro, Luminosité)"]
        SS["SessionService (Actions système)"]
        CS["CaffeineService (Inhibition de veille)"]
    end

    BINDS -->|Raccourcis globaux Hyprland| QS_SERVICES
    LW <--> LS
    NC <--> NS
    NT <--> NS
    OSD <--> OS
    PP --> SS
    BW <--> CS
```

### 📁 Arborescence du Projet

```
.
├── .bashrc                              # Configuration utilisateur du shell Bash interactif
├── .luacheckrc                          # Configuration luacheck (global hl, Lua 5.4)
├── setup.sh                             # Installateur modulaire et interactif Arch Linux
├── install/                             # Scripts d'étapes, bibliothèque et catalogues de paquets
│   ├── README.md                        # Documentation de l'installation automatisée
│   ├── lib.sh                           # Utilitaires partagés (--dry-run, logs, vérifs Arch/sudo)
│   ├── packages/                        # Catalogues déclaratifs (official-core, optional-*, aur)
│   └── steps/                           # Étapes modulaires (01-yay à 05-dotfiles)
├── CHANGELOG.md                         # Journal des modifications conforme à Keep a Changelog
├── LICENSE                              # Licence MIT
├── README.md                            # Présentation, installation et raccourcis
├── docs/                                # Documentations techniques détaillées
│   ├── architecture.md                  # Ce document
│   ├── bash.md                          # Configuration du shell Bash & intégration Wayland
│   ├── diagnostic-lags.md               # Guide de mesure CPU/mémoire/disque/GPU
│   ├── quickshell-bar.md                # Barre d'état et popups (LazyPopup)
│   ├── quickshell-launcher.md           # Lanceur d'applications & mode terminal '>'
│   ├── quickshell-notifications.md      # Serveur de notifications & Centre de Contrôle
│   ├── quickshell-session.md            # Actions de session, IPC et alerte batterie
│   ├── topbar-design.md                 # Design de la barre ardoise
│   ├── floating-popups-design.md        # Design des popups et toasts (variante A)
│   └── *-proposal.html                  # Maquettes interactives (barre, popups, panneau)
├── tests/
│   ├── agent-ws.test.lua              # Tests de l'intégration d'agent-ws (raccourci, bordure)
│   ├── formatters.test.cjs             # Tests de formatage (uptime, durée batterie, média, calendrier)
│   ├── idle-dim.test.cjs              # Tests de l'atténuation d'inactivité
│   ├── icon-resolver.test.cjs          # Tests de résolution d'icônes (lanceur et tâches)
│   ├── launcher-logic.test.cjs         # Tests du lanceur (MRU, commandes, calculatrice, fenêtres, cliphist)
│   ├── notification-groups.test.cjs    # Tests du regroupement et assainissement texte des notifications
│   ├── qml-sanity.test.cjs             # Contrôles statiques QML (délimiteurs, qmldir, zéro reliquat)
│   ├── setup-installer.test.cjs        # Tests de l'installateur setup.sh, catalogues et profils écrans
│   ├── system-metrics.test.cjs         # Tests du parsing /proc/stat, /proc/meminfo, /proc/net/dev
│   └── wheel-steps.test.cjs            # Tests des crans de molette et du défilement touchpad
└── .config/
    ├── hypr/
    │   ├── README.md                    # Documentation de la configuration Hyprland
    │   ├── hyprland.lua                 # Point d'entrée de configuration Hyprland (Lua)
    │   ├── agent-ws.lua                 # Raccourci et bordure des fenêtres d'agent-ws (facultatif)
    │   ├── binds.lua                    # Raccourcis clavier/souris et gestes hl.gesture
    │   ├── monitors.lua                 # Configuration déclarative des écrans
    │   ├── programs.lua                 # Applications par défaut et autostart UWSM
    │   ├── hypridle.conf                # Démon d'inactivité avec inhibit_sleep = 3
    │   ├── hyprlock.conf                # Écran de verrouillage
    │   ├── hyprpaper.conf               # Fond d'écran (bloc wallpaper{})
    │   ├── picture/                     # Fonds d'écran
    │   ├── profiles/
    │   │   ├── default.lua              # Profil matériel générique (multi-PC)
    │   │   └── local.lua.example        # Modèle de surcharge locale (local.lua ignoré par Git)
    │   └── scripts/
    │       ├── caffeine.sh              # Repli du mode caféine (anti-sommeil via systemd-inhibit)
    │       ├── check-dependencies.sh    # Validation de l'environnement (code de retour)
    │       └── idle-dim.sh              # Atténuation d'inactivité (hypridle) et rétablissement
    ├── kitty/
    │   └── kitty.conf                   # Terminal Kitty
    ├── starship.toml                    # Prompt Starship
    ├── uwsm/
    │   ├── env                          # Variables d'environnement partagées Wayland
    │   └── env-hyprland                 # Variables d'environnement spécifiques à Hyprland
    ├── xdg-desktop-portal/
    │   └── hyprland-portals.conf        # Choix des portails XDG (sélecteur de fichiers hdg-files)
    └── quickshell/
        ├── shell.qml                    # Point d'entrée ShellRoot (chargement à la demande)
        ├── theme/
        │   └── Theme.qml                # Tokens globaux : couleurs, typographie, ratios
        ├── wallpaper/
        │   ├── WallpaperService.qml     # Fonds d'écran, accents et thème Noir mat
        │   └── assets/                  # Fond noir pur
        ├── components/                  # Composants réutilisables
        │   ├── Formatters.js            # Formatage pur testable (uptime, autonomie, temps média, calendrier)
        │   ├── IconResolver.js          # Résolution partagée d'icônes et replis Nerd Font
        │   ├── LazyPopup.qml            # Loader paresseux, destroy-on-close ou keepAlive
        │   ├── ModulePopup.qml          # Popup flottante ancrée à la barre
        │   ├── MetricPopup.qml          # Cadre horizontal commun aux popups de métriques
        │   ├── Popup*.qml               # Texte, glyphes, boutons
        │   ├── WheelSteps.js            # Conversion du défilement en crans (molette et touchpad)
        │   ├── GlassSlider.qml          # Curseur commun (volume, luminosité, lecture)
        │   ├── GlassRim.qml, GlassSwitch.qml, SelectionLens.qml, PillButton.qml
        │   └── qmldir
        ├── services/                    # Services partagés entre barre, centre de contrôle, OSD et lanceur
        │   ├── AudioService.qml         # Sortie et micro PipeWire : volume, muet, choix de la sortie
        │   ├── BatteryService.qml       # Batterie UPower
        │   ├── ClipboardService.qml     # Historique cliphist
        │   └── qmldir
        ├── osd/
        │   ├── OsdService.qml           # Singleton d'état OSD réactif (volume, micro, luminosité)
        │   ├── OsdWindow.qml            # Pastille flottante Verre noir paresseuse (qs-osd)
        │   └── qmldir
        ├── caffeine/
        │   └── CaffeineService.qml      # Inhibition de veille et IPC
        ├── launcher/
        │   ├── LauncherService.qml      # Singleton IPC et raccourci, persistance asynchrone, cache, fenêtres
        │   ├── LauncherLogic.js         # Indexation, filtrage MRU, calculatrice sûre, fenêtres, cliphist
        │   ├── LauncherWindow.qml       # Fenêtre du lanceur : clavier et choix du mode
        │   └── components/              # Barre de recherche, grille, et une vue par mode ('>', '=', '@', ':')
        ├── notifications/
        │   ├── NotificationService.qml  # Démon D-Bus, filtrage, DND persisté, bloc-notes
        │   ├── NotificationCenter.qml   # Centre de Contrôle haut-centré
        │   ├── NotificationToastWindow.qml # Pile de toasts
        │   ├── ToastLifetime.qml        # Temps restant d'un toast
        │   ├── NotificationGroups.js    # Regroupement, tri, temps relatifs et plainText
        │   └── components/              # QuickSettings, curseurs, liste, bloc-notes, DisplayProfilePicker, WallpaperPicker
        ├── session/
        │   ├── SessionService.qml       # Actions système (verrouiller, veille, etc.) et IPC
        │   ├── BatteryAlert.qml         # Alerte batterie faible / critique
        │   ├── IdleService.qml          # Inactivité de la session (suspend les lectures périodiques)
        │   ├── ScreenService.qml        # Écran cible des fenêtres du shell
        │   └── MonitorRecovery.qml      # Récupération quand plus aucun écran n'est actif
        └── bar/
            ├── BacklightService.qml     # Singleton partagé de luminosité (/sys/class/backlight/*)
            ├── SystemMetricsService.qml # Singleton partagé CPU/RAM/réseau
            ├── SystemMetrics.js         # Parsing pur /proc/stat, /proc/meminfo, /proc/net/dev
            ├── BarWindow.qml            # Surface Layer-Shell avec zone exclusive
            ├── BarContent.qml           # Sections gauche, centre, droite
            ├── sections/                # LeftSection, CenterSection, RightSection
            ├── components/              # BarPillButton
            ├── modules/                 # Lanceur, bureaux, CPU, RAM, réseau, MPRIS, fenêtre active,
            │                            # tâches, tray, presse-papier, caféine, luminosité, volume,
            │                            # batterie, notifications, horloge, énergie
            └── popups/                  # App, Battery, Clipboard, Clock, Mpris, Network, Power, Tray, Volume
```

---

## 🗄️ 3. Modélisation des Données & Persistance

- **Tokens & Ratios Globaux (`Theme.qml`) :** Singleton centralisant les palettes de couleurs (`Qt.rgba`), les polices typographiques, les constantes d'animation, les dimensions fixes standardisées (`notificationPanelWidth: 480`, `notificationToastWidth: 380`) et les fonctions de calcul proportionnel d'écran (`relWidth`, `relHeight`, `metricWidth`, `networkWidth`, `musicWidth`).
- **Historique de Fréquence des Applications (`launcher_history.json`) :** Suivi persistant du nombre de lancements par application sous `$XDG_STATE_HOME/quickshell/launcher_history.json` pour garantir un tri MRU (Most Recently/Frequently Used) instantané.
- **Historique des Commandes Terminal (`cmd_history.json`) :** Suivi persistant de la fréquence des commandes shell lancées via le préfixe `>` dans `$XDG_STATE_HOME/quickshell/cmd_history.json` pour alimenter le Top 5 interactif.
- **Apparence & Ne Pas Déranger (`appearance.json`, `notifications.json`) :** Sauvegarde asynchrone par `JsonAdapter` du fond d'écran choisi, des options *Thème assorti* / *Noir mat* (`appearance.json`) et de l'état DND (`notifications.json`) sous `$XDG_STATE_HOME/quickshell/by-shell/<id>/`.
- **Bloc-Notes Persistant (`scratchpad.txt`) :** Sauvegarde asynchrone débouncée des notes rapides du Centre de Contrôle sous `$XDG_STATE_HOME/quickshell/scratchpad.txt`.
- **Profils Matériels d'Écran (`profiles/*.lua`) :** `profiles/default.lua` fournit un repli générique multi-PC (`preferred` / `auto` / 8 bits). Une machine peut définir ses écrans dans `profiles/local.lua` (ignoré par Git, créé depuis `profiles/local.lua.example`).

---

## ⚡ 4. Stack Technique Justifiée

| Technologie / Outil | Version | Rôle | Justification du Choix |
|:---|:---|:---|:---|
| **Hyprland** | `>= 0.57.0` | Compositeur Wayland dynamique | Performance GPU, architecture Wayland native et configuration Lua typée. |
| **UWSM** | `>= 0.20` | Gestionnaire de session Wayland | Intégration Systemd native, gestion des tranches cgroups et autostart standardisé. |
| **Quickshell** | `>= 0.3.2` | Shell unifié (Bar, Notifs, Session, Launcher) | Moteur QtQuick/QML C++, réactivité événementielle, bindings Wayland directs et zéro surcoût. |
| **PipeWire / WirePlumber**| `>= 1.0` | Serveur audio & multimédia | Suivi événementiel sans polling via `PwObjectTracker`, latence ultra-faible. |
| **UPower** | Standard | Suivi batterie & autonomie | API D-Bus standard pour niveau, autonomie et puissance (compatible `auto-cpufreq` via lecture sysfs `scaling_governor`). |
| **Kitty** | Standard | Émulateur de terminal GPU | Rendu OpenGL matériel, support étendu des polices Nerd Font et faible latence. |
| **Starship** | Standard | Prompt de shell universel | Vitesse d'exécution en Rust, compatibilité multi-shell. |
| **Bash** | Standard | Shell interactif & environnement utilisateur | Shell POSIX standard, gestion portable du PATH local, umask sécurisé et intégration portails Wayland. |

---

## 🛡️ 5. Stratégie de Sécurité & Robustesse

1. **Isolation des Processus & Services UWSM :**
   - Toutes les applications et commandes terminal lancées depuis le lanceur Quickshell, les modules de barre ou les raccourcis Hyprland sont exécutées dans leur propre unité Systemd via `uwsm app -- <commande>`.
   - Les démons persistants de la session (`quickshell --no-duplicate`, `wl-paste`, etc.) sont lancés comme services utilisateur via `uwsm app -t service --` dans `programs.lua`. `hypridle`, `hyprpaper` et `hyprpolkitagent` tournent sous leur propre unité systemd, qui les relance en cas d'arrêt anormal. Les raccourcis du shell passent par le protocole Hyprland `global_shortcuts`, sans lancer de processus, et les variables de session sont déclarées dans `.config/uwsm/env` et `.config/uwsm/env-hyprland`.
2. **Gestion Sécurisée de la Veille (`hypridle.conf`) :**
   - Directive `inhibit_sleep = 3` (*lock notify*) activée pour empêcher la mise en veille avant que le verrouillage par `hyprlock` ne soit effectif, éliminant tout risque de session visible lors de la reprise.
3. **Idempotence & Sécurité des Scripts Shell :**
   - Tous les scripts utilitaires respectent strictement la directive `set -euo pipefail`.
   - Contrôle systématique via `shellcheck` et absence de toute variable non initialisée.
4. **Presse-papiers :**
   - L'historique `cliphist` peut contenir des mots de passe : il est purgé à chaque ouverture de session et à chaque verrouillage.
5. **Zéro Chemin en Dur & Confidentialité :**
   - Utilisation exclusive des variables d'environnement `$HOME`, `$XDG_CONFIG_HOME`, `$XDG_STATE_HOME` et `os.getenv("HOME")`.
   - Exclusion absolue des fichiers secrets (`credentials`, `.env`) dans `.gitignore`.
6. **Fenêtres de l'agent IA (`agent-ws.lua`, facultatif) :**
   - Avec [agent-ws](https://github.com/hdg-zero/agent-ws), l'agent affiche ses fenêtres dans la session depuis un autre compte Linux. Une fenêtre pouvant imiter une demande de mot de passe, celles de l'agent ont une bordure de 3 px, `rgb(e2bd8f)`. Les autres fenêtres n'en ont pas (`border_size = 0`).
   - À l'ouverture d'une fenêtre, l'UID du processus est lu dans `/proc/<pid>/status`, car Hyprland 0.57 n'a pas de règle sur le contexte de sécurité Wayland. Le titre et la classe sont choisis par l'application et ne prouvent rien.
   - Est marquée toute fenêtre d'un compte autre que le compte principal et root. `AGENT_UID` seul ne suffit pas : root dans le conteneur a un UID subordonné sur l'hôte. Une fenêtre Wayland dont le processus est introuvable est aussi marquée, car un programme peut transmettre sa connexion à un autre processus puis se terminer.
   - Le terminal ouvert par `agent-ws terminal` appartient au compte principal : il reçoit la même bordure par sa classe `agent-ws`.
   - **Limites :** aucune bordure en plein écran, et l'agent peut demander le plein écran ; les fenêtres X11 déclarent elles-mêmes leur PID (l'agent n'a pas accès à X11) ; un PID libéré puis réattribué à un processus du compte principal tromperait la vérification. L'absence de bordure n'est donc pas une preuve.

---

## 🚨 6. Résilience, Gestion des Erreurs & Observabilité

- **Cascade de Résolution d'Icônes Infaillible :**
  - Moteur de recherche d'icônes à 5 niveaux dans `IconResolver.js` (chemin direct, recherche minuscules, suppression du préfixe reverse-DNS `org.gnome.*`, dictionnaire d'alias et icône de secours Nerd Font thématique contextuelle selon la catégorie).
- **Filtrage Anti-Spam des Notifications :**
  - Rejet automatique des notifications fantômes sans titre ni corps générées par les mises à jour DBus de certains démons d'arrière-plan (`StatusNotifierItem:IconName`).
- **Validation Automatisée de l'Environnement :**
  - Le script [`check-dependencies.sh`](../.config/hypr/scripts/check-dependencies.sh) vérifie chaque dépendance obligatoire et optionnelle et émet un code de retour strict (`exit 0` / `exit 1`).

---

## 🚀 7. Performance, Scalabilité & Caching

- **Lazy Loading des Fenêtres Secondaires :**
  - Le lanceur, le centre de contrôle, les toasts et l'OSD ne sont pas préchargés en mémoire. Ils sont instanciés via des `Loader` déclaratifs dans `shell.qml` uniquement lors de leur activation et détruits à la fermeture.
- **Popups et toasts Verre noir :**
  - Neuf popups compactes (220–340 px), contrôles natifs et accent partagé avec le panneau. Les toasts conservent leur temps restant pendant le survol et les changements de la pile. Voir [le design A](floating-popups-design.md).
- **Cycle de Vie Destroy-on-Close des Popups (`LazyPopup.qml`) :**
  - Les popups de la barre d'état détruisent leur surface Wayland et buffers GPU dès l'animation de fermeture terminée. Exception : une popup déclarée `keepAlive` (celle du tray) est conservée après sa première ouverture pour ne pas recréer sa surface à chaque survol.
- **Élimination Intégrale du Polling :**
  - Volume audio PipeWire suivi réactivement par `PwObjectTracker`.
  - Bluetooth et Wi-Fi pilotés nativement via `Quickshell.Bluetooth` et `Quickshell.Networking` (zéro fork shell). `Quickshell.Bluetooth` parle à `org.bluez`, que servent aussi bien hdg-bluetooth que BlueZ.
  - Luminosité centralisée dans `BacklightService.qml` (lecture sysfs asynchrone via `FileView`, zéro polling `brightnessctl` par écran).
  - Horloge cadencée à la minute (`SystemClock.Minutes`).
  - Métriques CPU, RAM et réseau lues par une seule minuterie (3 s, 1,5 s avec la popup réseau ouverte), suspendue pendant l'inactivité (`IdleService`).
- **Modèles de listes stables :**
  - Les listes (tâches, bureaux, notifications, toasts, presse-papiers) passent par `ScriptModel` ou un modèle natif : un changement ne recrée que les lignes concernées. L'historique des notifications est limité à 100 entrées.
- **Maintien du Thread Graphique Dédié :**
  - Utilisation exclusive du composant natif et thread-safe `IconImage` (`Quickshell.Widgets`) pour éviter tout risque de crash de texture sous Qt 6 / Wayland.
  - Exécutions externes toujours asynchrones via `Quickshell.execDetached`.
