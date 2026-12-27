<div align="center">

# hdg-hyprland

**Un bureau Wayland sobre, sombre et cohérent : Hyprland en Lua, et tout le shell écrit à la main en Quickshell.**

[![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B-8297a6?style=flat-square&logo=hyprland&logoColor=white)](https://hypr.land)
[![Quickshell](https://img.shields.io/badge/Quickshell-0.3.2%2B-8297a6?style=flat-square&logo=qt&logoColor=white)](https://quickshell.org)
[![UWSM](https://img.shields.io/badge/session-UWSM-8297a6?style=flat-square)](https://github.com/Vladimir-csp/uwsm)
[![Wayland](https://img.shields.io/badge/Wayland-natif-8297a6?style=flat-square&logo=wayland&logoColor=white)](https://wayland.freedesktop.org)
[![Arch Linux](https://img.shields.io/badge/Arch_Linux-testé-8297a6?style=flat-square&logo=archlinux&logoColor=white)](https://archlinux.org)
[![Version](https://img.shields.io/github/v/tag/hdg-zero/hdg-hyprland?style=flat-square&color=8297a6&label=version)](CHANGELOG.md)
[![Licence MIT](https://img.shields.io/badge/licence-MIT-8297a6?style=flat-square)](LICENSE)

**[Site du projet](https://hdg-zero.github.io/hdg-hyprland/)**

</div>

Pas de Waybar, de SwayNC, de wlogout ni de rofi : la barre, les popups, le centre de contrôle, les notifications et le lanceur forment **une seule application Quickshell**, avec la même palette, les mêmes coins et la même typographie partout. Les fenêtres secondaires ne sont créées qu'à l'ouverture, et toutes les dimensions suivent la taille de l'écran, du 720p au 4K.

## Fonctionnalités

### Barre d'état
- Bureaux occupés et actifs, changement au clic ou à la molette.
- CPU, RAM et débit réseau en direct, lus en asynchrone.
- Lecteur de musique MPRIS avec pochette, progression interactive et sélecteur de source.
- Fenêtres ouvertes défilantes, titre de la fenêtre active centré dans l'espace libre.
- Tray regroupé dans une seule pastille avec menus contextuels natifs, historique du presse-papier (cliphist), mode Caféine.
- Luminosité et volume à la molette, basculement rapide des sorties audio au clic gauche, batterie (autonomie, watts et gouverneur CPU), horloge avec calendrier navigable, menu énergie sécurisé.
- OSD flottant paresseux pour volume, micro et luminosité (pratique en plein écran).
- Une barre par écran, sur toutes les sorties connectées.

### Centre de contrôle et notifications
- Serveur de notifications D-Bus natif, sans démon tiers.
- Cinq réglages rapides natifs : Wi-Fi, Bluetooth, Caféine, micro et audio.
- Sélecteur rapide de profils d'écrans à la volée (*Étendu*, *Interne seul*, *Externe seul*, *Miroir*) et sélecteur de fonds d'écran.
- Curseurs de volume et de luminosité, mode Ne pas déranger persistant (les alertes critiques restent visibles).
- Notifications groupées par application, avec dépliage et suppression par groupe.
- Bloc-notes persistant avec suivi du curseur, prêt à la saisie dès l'ouverture (<kbd>SUPER</kbd> + <kbd>F</kbd>).
- Toasts qui se mettent en pause au survol, quatre au maximum, sans doublons.
- Alerte de batterie faible (20 %) et critique (10 %).

### Lanceur
- Grille de 5 colonnes, triée selon tes applications les plus lancées.
- Modes intégrés par préfixe : `>` commande dans Kitty (avec top 5 historique), `=` calculatrice en direct, `@` saut rapide vers une fenêtre ouverte, `:` recherche dans l'historique du presse-papiers.
- Navigation entièrement au clavier, animation d'ouverture légère.

### Hyprland et session
- Configuration Hyprland 100 % Lua : raccourcis, gestes touchpad (`hl.gesture`), programmes, règles et écrans.
- Profils matériels Lua (`profiles/default.lua` générique, surcharge locale `profiles/local.lua` ignorée par Git) : écran interne, écrans externes connus et repli automatique.
- Session UWSM : chaque application tourne dans sa propre unité systemd.
- Veille et verrouillage avec hypridle et hyprlock, verrouillage garanti avant la suspension (`inhibit_sleep = 3`).

### Applications intégrées

Cinq outils écrits pour ce bureau, dans la même palette ([les voir sur le site](https://hdg-zero.github.io/hdg-hyprland/#applications)), et agent-ws, facultatif :

| Outil | Rôle | Accès |
|:---|:---|:---|
| [hdg-files](https://github.com/hdg-zero/hdg-files) | Fichiers | <kbd>SUPER</kbd> + <kbd>E</kbd>, ouverture des dossiers, « Afficher dans le dossier », fenêtres « Ouvrir » et « Enregistrer sous » des autres applications |
| [hdg-nm](https://github.com/hdg-zero/hdg-nm) | Wi-Fi, filaire, VPN | <kbd>SUPER</kbd> + <kbd>N</kbd>, clic droit sur le réseau dans la barre ou sur la tuile Wi-Fi |
| [hdg-bluetooth](https://github.com/hdg-zero/hdg-bluetooth) | Service et gestionnaire Bluetooth | <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>B</kbd>, clic droit sur la tuile Bluetooth |
| [hdg-disk](https://github.com/hdg-zero/hdg-disk) | Espace disque, volumes, santé, montage automatique | <kbd>SUPER</kbd> + <kbd>D</kbd>, menu d'un dossier dans hdg-files |
| [hdg-audio](https://github.com/hdg-zero/hdg-audio) | Mélangeur PipeWire | Clic droit sur le volume dans la barre, bouton de sa popup, touches de volume du clavier |
| [agent-ws](https://github.com/hdg-zero/agent-ws) (facultatif) | Compte Linux et conteneur séparés pour les agents IA | <kbd>SUPER</kbd> + <kbd>A</kbd>, lanceur (« Agent IA ») |

Si agent-ws est configuré, les fenêtres ouvertes par l'agent ont une bordure ambre de 3 px. Elle disparaît en plein écran : ne saisis pas de mot de passe dans une fenêtre plein écran que tu n'as pas ouverte. Détails dans [l'architecture](docs/architecture.md).

## Design

Le shell suit le système de design **Verre noir** (voir [quickshell-verre-noir.md](docs/quickshell-verre-noir.md)) : fond noir pur (`#000000`) pensé pour les écrans AMOLED (également appliqué à Kitty et Starship), plaques de verre translucides (ou thème **Noir mat** opaque sans flou), typographie **Inter** + **JetBrainsMono Nerd Font**, 8 fonds géométriques légers (et Noir pur), et couleur d'accent adaptée au fond d'écran actif.

| | Couleur | Usage |
|:---:|:---|:---|
| ![](https://img.shields.io/badge/-%20%20%20%20-000000?style=flat-square) | `#000000` | Fond de la barre et thème Noir mat |
| ![](https://img.shields.io/badge/-%20%20%20%20-9fb6c6?style=flat-square) | `#9fb6c6` | Accent par défaut (ou assorti au fond d'écran) |
| ![](https://img.shields.io/badge/-%20%20%20%20-eef1f4?style=flat-square) | `#eef1f4` | Texte principal |
| ![](https://img.shields.io/badge/-%20%20%20%20-9fcbb0?style=flat-square) | `#9fcbb0` | Succès |
| ![](https://img.shields.io/badge/-%20%20%20%20-e2bd8f?style=flat-square) | `#e2bd8f` | Avertissement |
| ![](https://img.shields.io/badge/-%20%20%20%20-e8928c?style=flat-square) | `#e8928c` | Énergie, actions destructives |

Quelques principes :
- **Une seule identité visuelle** pour la barre, les popups, le panneau et les toasts.
- **Des proportions, pas des pixels** : la barre mesure 2,4 % de la hauteur de l'écran (24 px en 720p, 26 px en 1080p, 35 px en 1440p) et les modules prennent un pourcentage de la largeur.
- **Rien d'inutile à l'écran** : les icônes remplacent les libellés évidents, les noms complets restent accessibles.

Les maquettes interactives des choix de design sont dans `docs/` : [barre](docs/topbar-proposal.html), [popups](docs/floating-popups-proposal.html) et [centre de notifications](docs/notification-panel-proposal.html).

## Installation

### Prérequis

Une machine **Arch Linux** déjà installée (réseau actif et utilisateur standard avec `sudo`). Le script `setup.sh` installe automatiquement les paquets officiels, `yay`, les services systemd, le gestionnaire de connexion (`greetd` + `tuigreet` recommandé, `ly`, `sddm` ou inchangé) et les liens symboliques dans `~/.config` et `~/.bashrc` :

- **Socle obligatoire (`install/packages/official-core.txt`) :** `hyprland` (0.57+), `quickshell` (0.3.2+), `uwsm`, `kitty`, `hypridle`, `hyprlock`, `hyprpaper`, `hyprpolkitagent`, `hyprshot`, portails Wayland, PipeWire/WirePlumber, UPower, NetworkManager, BlueZ, `brightnessctl`, `playerctl`, `wl-clipboard`, `cliphist`, `libnotify`, polices `Inter` (`inter-font`) et `JetBrainsMono Nerd Font`, `bat`, `eza`, `fd` et `ripgrep`.
- **hdg-audio :** obligatoire pour les touches de volume, installé depuis sa dernière version GitHub après vérification de la somme de contrôle.
- **Optionnels (`install/packages/optional-*.txt`) :** `starship`, `btop`, `hyprsunset`, `jq`, `earlyoom`, `bitwarden`, `mullvad-vpn`, `imagemagick`, `ghostscript`.
- **Autres outils hdg (`install/packages/hdg-tools.txt`) :** compilés depuis leurs dépôts avec les outils bureau optionnels, voir [Applications intégrées](#applications-intégrées).
- **agent-ws (facultatif) :** jamais installé sans demande explicite, `--yes` compris. Réponds oui à la question de l'assistant ou passe `--with-agent-ws`, puis lance `agent-ws setup` et `hyprctl reload`. Sans lui, le bureau est identique, sans raccourci ni règle de fenêtre en plus.
- **Montage automatique des clés USB et disques externes (facultatif) :** assuré par l'agent de [hdg-disk](https://github.com/hdg-zero/hdg-disk#montage-automatique) (0.6.0+), `hdg-disk-agent.service`, activé par `setup.sh` si hdg-disk est installé. Pour l'installer seul : `sudo pacman -U` avec le paquet de ses [versions publiées](https://github.com/hdg-zero/hdg-disk/releases), puis `systemctl --user enable --now hdg-disk-agent.service`. Sans hdg-disk, le reste du bureau fonctionne et les volumes se montent à la demande.

Le script `check-dependencies.sh` vérifie automatiquement la présence des dépendances à la fin de l'installation.

### Mise en place

```bash
# 1. Cloner le dépôt
git clone https://github.com/hdg-zero/hdg-hyprland.git
cd hdg-hyprland

# 2. Simuler puis lancer l'assistant interactif (paquets, yay, services, display manager, dotfiles)
./setup.sh --dry-run
./setup.sh

# Ou déployer uniquement les liens symboliques (sauvegarde auto .bak.<timestamp>)
./setup.sh --only dotfiles
```

Voir [install/README.md](install/README.md) pour les modes non interactifs (`--minimal`, `--yes`, `--dm`, `--keymap`, `--skip-aur`, `--with-agent-ws`) et le détail des catalogues. Redémarre ensuite le PC pour ouvrir la session **Hyprland (uwsm-managed)** depuis `greetd`/`tuigreet` (ou ton gestionnaire de connexion).

## Raccourcis clavier

Les raccourcis des bureaux fonctionnent en **AZERTY (`fr`)** et en **QWERTY (`us`)** (double liaison `&`…`à` et `1`…`0`).

| Raccourci | Action |
|:---|:---|
| <kbd>SUPER</kbd> + <kbd>Espace</kbd> | Lanceur d'applications |
| <kbd>SUPER</kbd> + <kbd>F</kbd> | Centre de contrôle et notifications |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>F</kbd> | Basculer le plein écran |
| <kbd>SUPER</kbd> + <kbd>Q</kbd> | Terminal (Kitty) |
| <kbd>SUPER</kbd> + <kbd>E</kbd> | Fichiers (hdg-files) |
| <kbd>SUPER</kbd> + <kbd>N</kbd> | Réseau (hdg-nm), ouvrir ou fermer |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>B</kbd> | Bluetooth (hdg-bluetooth), ouvrir ou fermer |
| <kbd>SUPER</kbd> + <kbd>D</kbd> | Stockage (hdg-disk) |
| <kbd>SUPER</kbd> + <kbd>C</kbd> | Fermer la fenêtre active |
| <kbd>SUPER</kbd> + <kbd>V</kbd> | Basculer la fenêtre en flottant |
| <kbd>SUPER</kbd> + <kbd>P</kbd> | Pseudo-tiling |
| <kbd>SUPER</kbd> + <kbd>J</kbd> / <kbd>SHIFT</kbd> + <kbd>J</kbd> | Basculer / permuter le split (`dwindle`) |
| <kbd>SUPER</kbd> + <kbd>←</kbd> <kbd>→</kbd> <kbd>↑</kbd> <kbd>↓</kbd> | Changer de fenêtre |
| <kbd>SUPER</kbd> + <kbd>CTRL</kbd> + <kbd>←</kbd> <kbd>→</kbd> | Focus écran gauche / droite |
| <kbd>SUPER</kbd> + <kbd>ALT</kbd> + flèches | Redimensionner la fenêtre |
| <kbd>SUPER</kbd> + <kbd>&</kbd>…<kbd>à</kbd> / <kbd>1</kbd>…<kbd>0</kbd> | Aller au bureau 1 à 10 |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>&</kbd>…<kbd>à</kbd> / <kbd>1</kbd>…<kbd>0</kbd> | Envoyer la fenêtre au bureau 1 à 10 |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>←</kbd> <kbd>→</kbd> | Bureau précédent / suivant |
| <kbd>SUPER</kbd> + <kbd>S</kbd> | Afficher le bureau spécial (scratchpad) |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>S</kbd> | Envoyer la fenêtre au scratchpad |
| <kbd>SUPER</kbd> + <kbd>I</kbd> / <kbd>Y</kbd> / <kbd>U</kbd> | Capture de l'écran / de la fenêtre / d'une zone |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>L</kbd> | Verrouiller la session |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>C</kbd> | Mode Caféine (écran maintenu allumé) |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>Espace</kbd> | Changer de disposition clavier (`fr`/`us`) |
| <kbd>SUPER</kbd> + <kbd>B</kbd> / <kbd>R</kbd> | Bitwarden / Mullvad |
| <kbd>SUPER</kbd> + <kbd>A</kbd> | Terminal de l'agent IA, si agent-ws est installé |

À la souris et au touchpad : <kbd>SUPER</kbd> + clic gauche (ou <kbd>CTRL</kbd> gauche) pour déplacer une fenêtre, <kbd>SUPER</kbd> + clic droit (ou <kbd>ALT</kbd> gauche) pour la redimensionner, <kbd>SUPER</kbd> + molette pour changer de bureau. Les touches multimédia (volume, luminosité, lecture) fonctionnent aussi écran verrouillé.

Au touchpad (`hl.gesture`) : 3 doigts gauche/droite pour changer de bureau (instantané, sans slide), 3 doigts haut/bas pour activer/quitter le plein écran, 4 doigts haut pour ouvrir Kitty, 4 doigts bas pour fermer la fenêtre active.

## Personnalisation

| Je veux changer… | Fichier |
|:---|:---|
| Les raccourcis | `.config/hypr/binds.lua` |
| Le terminal, les gestionnaires (fichiers, réseau, Bluetooth, stockage), les programmes au démarrage | `.config/hypr/programs.lua` |
| La bordure des fenêtres de l'agent IA | `.config/hypr/agent-ws.lua` |
| Mon écran (résolution, fréquence, échelle) | `.config/hypr/profiles/local.lua` (copié depuis `local.lua.example`, prioritaire sur `default.lua`) |
| Les couleurs, polices et rayons du shell | `.config/quickshell/theme/Theme.qml` |
| Le fond d'écran de départ | `.config/hypr/hyprpaper.conf` |
| Les fonds d'écran proposés et leurs accents | `.config/quickshell/wallpaper/WallpaperService.qml` (images dans `.config/hypr/picture/`) |
| Les modules de la barre et leur ordre | `.config/quickshell/bar/sections/` |
| L'écran de verrouillage et la veille | `.config/hypr/hyprlock.conf`, `.config/hypr/hypridle.conf` |
| Le sélecteur de fichiers des applications (hdg-files, sinon GTK) | `.config/xdg-desktop-portal/hyprland-portals.conf` (une fois le dossier lié, `hdg-files --set-portal` et `--unset-portal` modifient le fichier du dépôt) |
| Les variables d'environnement UWSM | `.config/uwsm/env`, `.config/uwsm/env-hyprland` |

## Documentation

| Document | Contenu |
|:---|:---|
| [Installation Arch Linux](install/README.md) | Assistant `setup.sh`, catalogues de paquets, `yay`, `greetd`/`tuigreet`, profils écrans |
| [Architecture](docs/architecture.md) | Fonctionnement d'ensemble, arborescence, données, sécurité, performances |
| [Design Verre noir](docs/quickshell-verre-noir.md) | Tokens de thème, flou Hyprland, thème Noir mat et fonds d'écran |
| [Barre d'état](docs/quickshell-bar.md) | Modules, popups et chargement à la demande |
| [Centre de contrôle et notifications](docs/quickshell-notifications.md) | Serveur D-Bus, panneau, toasts |
| [Lanceur](docs/quickshell-launcher.md) | Recherche, historique, mode commande |
| [Session](docs/quickshell-session.md) | Actions système, IPC, alerte batterie |
| [Configuration Hyprland](.config/hypr/README.md) | Fichiers Lua et gestion des écrans |
| [Bash](docs/bash.md) | `.bashrc`, alias et correctif Bluetooth |
| [Diagnostic des ralentissements](docs/diagnostic-lags.md) | Mesurer CPU, mémoire, disque et GPU |
| [Changelog](CHANGELOG.md) | Historique des versions |

## Feuille de route

- [x] Barre d'état multi-écrans et popups chargées à la demande
- [x] Serveur de notifications et centre de contrôle
- [x] Lanceur natif avec mode commande
- [x] Historique du presse-papier et alerte batterie
- [x] Sélecteur de fonds d'écran intégré à Quickshell
- [x] Gestion des profils d'écran à la volée depuis le centre de contrôle
- [x] OSD flottant et basculement des sorties audio / détails batterie

## Licence

Distribué sous licence MIT. Voir [LICENSE](LICENSE).
