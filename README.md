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

![Le bureau, avec la barre et ses applications](site/img/apercu.png)

Pas de Waybar, de SwayNC, de wlogout ni de rofi : la barre, les popups, le centre de contrôle, les notifications et le lanceur forment **une seule application Quickshell**, avec la même palette, les mêmes coins et la même typographie partout. Les fenêtres secondaires ne sont créées qu'à l'ouverture, et les dimensions suivent la taille de l'écran, du 720p au 4K.

## Fonctionnalités

### Barre d'état
- Une barre par écran : bureaux, fenêtres ouvertes et titre de la fenêtre active.
- Processeur, mémoire, réseau, luminosité, volume et batterie, réglables ou détaillés sur place.
- Lecteur de musique avec pochette et progression, choix de la sortie audio, calendrier.
- Historique du presse-papiers, applications en arrière-plan, mode Caféine et menu énergie.

### Centre de contrôle et notifications
- Serveur de notifications intégré : groupes par application, toasts en pause au survol, mode Ne pas déranger.
- Réglages rapides : Wi-Fi, Bluetooth, Caféine, micro et audio, volume et luminosité.
- Profils d'écran (*Étendu*, *Interne seul*, *Externe seul*, *Miroir*), fonds d'écran et thème.
- Bloc-notes prêt à la saisie dès l'ouverture.
- Alertes de batterie à 20 % et 10 %, et pastille à l'écran pour le volume, le micro et la luminosité.

### Lanceur
- Applications triées selon l'usage, recherche insensible aux accents, navigation au clavier.
- Un préfixe change de mode : `>` commande, `=` calculatrice, `@` fenêtre ouverte, `:` presse-papiers.

### Hyprland et session
- Configuration entièrement en Lua, avec un profil d'écran propre à chaque machine.
- Session UWSM : chaque application a sa propre unité systemd.
- Verrouillage garanti avant la veille.
- Un raccourci vers un programme absent le signale, au lieu de ne rien faire.

### Applications intégrées

Six outils écrits pour ce bureau, dans la même palette ([les voir sur le site](https://hdg-zero.github.io/hdg-hyprland/#applications)), et agent-ws, facultatif :

| Outil | Rôle | Accès |
|:---|:---|:---|
| [hdg-files](https://github.com/hdg-zero/hdg-files) | Fichiers | <kbd>SUPER</kbd> + <kbd>E</kbd>, ouverture des dossiers, « Afficher dans le dossier », fenêtres « Ouvrir » et « Enregistrer sous » des autres applications |
| [hdg-nm](https://github.com/hdg-zero/hdg-nm) | Wi-Fi, filaire, VPN | <kbd>SUPER</kbd> + <kbd>N</kbd>, clic droit sur le réseau dans la barre ou sur la tuile Wi-Fi |
| [hdg-bluetooth](https://github.com/hdg-zero/hdg-bluetooth) | Service et gestionnaire Bluetooth | <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>B</kbd>, clic droit sur la tuile Bluetooth |
| [hdg-disk](https://github.com/hdg-zero/hdg-disk) | Espace disque, volumes, santé, montage automatique | <kbd>SUPER</kbd> + <kbd>D</kbd>, menu d'un dossier dans hdg-files |
| [hdg-audio](https://github.com/hdg-zero/hdg-audio) | Mélangeur PipeWire | Clic droit sur le volume dans la barre, bouton de sa popup, touches de volume du clavier |
| [hdg-share](https://github.com/hdg-zero/hdg-share) | Échanges avec le téléphone, par l'application LocalSend | <kbd>SUPER</kbd> + <kbd>T</kbd>, notifications |
| [agent-ws](https://github.com/hdg-zero/agent-ws) (facultatif) | Compte Linux et conteneur séparés pour les agents IA | <kbd>SUPER</kbd> + <kbd>A</kbd>, lanceur (« Agent IA »), icône de la barre (ouvrir ou fermer la session) |

Si agent-ws est configuré, les fenêtres ouvertes par l'agent et les terminaux Kitty où sa session est lancée ont une bordure ambre de 3 px. Elle disparaît en plein écran : ne saisis pas de mot de passe dans une fenêtre plein écran que tu n'as pas ouverte. Détails dans [l'architecture](docs/architecture.md).

## Design

Le shell suit le design [Verre noir](docs/quickshell-verre-noir.md) : du noir pur pour les écrans AMOLED, des plaques de verre translucides ou un thème **Noir mat** opaque, les polices **Inter** et **JetBrainsMono Nerd Font**, sept fonds d'écran géométriques et Noir pur, et un accent qui peut suivre le fond.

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

## Installation

Il faut une machine **Arch Linux** installée, connectée au réseau, avec un utilisateur disposant de `sudo`.

```bash
git clone https://github.com/hdg-zero/hdg-hyprland.git
cd hdg-hyprland
./setup.sh --dry-run   # simuler, sans rien modifier
./setup.sh             # installer
```

L'assistant installe les paquets, active les services, propose un gestionnaire de connexion et lie la configuration dans `~/.config`. Un fichier existant est sauvegardé en `.bak.<date>`. Redémarre ensuite et choisis la session **Hyprland (uwsm-managed)**.

| Composant | Installation |
|:---|:---|
| Socle : Hyprland, Quickshell, UWSM, Kitty, PipeWire, portails, polices | Toujours |
| hdg-audio, dont dépendent les touches de volume | Toujours |
| hdg-files, hdg-nm, hdg-bluetooth, hdg-disk, hdg-share, Starship, btop, hyprsunset, earlyoom, gvfs | Proposés, inclus avec `--yes` |
| Bitwarden, Mullvad, ImageMagick, Ghostscript | Proposés |
| agent-ws | Seulement sur demande, `--yes` compris : `--with-agent-ws`, puis `agent-ws setup` et `hyprctl reload` |

Les applications hdg viennent du dépôt pacman signé [hdg-pacman](https://github.com/hdg-zero/hdg-pacman). L'installateur ajoute ce dépôt et sa clé à pacman : `sudo pacman -Syu` met ensuite les applications à jour avec le reste du système.

Le bureau fonctionne sans les composants facultatifs. Sans hdg-disk, les volumes amovibles ne sont pas montés automatiquement. Sans gvfs, hdg-files n'ouvre pas les partages réseau. Ce que chaque application ajoute au système est dans le [tableau des dépendances](install/README.md#dépendances-des-applications-hdg).

hdg-share n'échange rien avant que tu choisisses un réseau : réponds « Recevoir ici » à sa notification, ou lance `hdg-share network allow`. En cas de problème, `hdg-share doctor` donne la commande qui corrige.

Les options, le contenu des catalogues et les services activés sont décrits dans le [guide d'installation](install/README.md).

## Raccourcis clavier

Les raccourcis des bureaux fonctionnent en AZERTY (`&`…`à`) et en QWERTY (`1`…`0`).

| Raccourci | Action |
|:---|:---|
| <kbd>SUPER</kbd> + <kbd>Espace</kbd> | Lanceur d'applications |
| <kbd>SUPER</kbd> + <kbd>F</kbd> | Centre de contrôle et notifications |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>F</kbd> | Basculer le plein écran |
| <kbd>SUPER</kbd> + <kbd>Q</kbd> | Terminal (Kitty) |
| <kbd>SUPER</kbd> + <kbd>E</kbd> | Fichiers (hdg-files) |
| <kbd>SUPER</kbd> + <kbd>N</kbd> | Réseau (hdg-nm), ouvrir ou fermer |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>B</kbd> | Bluetooth (hdg-bluetooth), ouvrir ou fermer |
| <kbd>SUPER</kbd> + <kbd>D</kbd> | Stockage (hdg-disk), ouvrir ou fermer |
| <kbd>SUPER</kbd> + <kbd>T</kbd> | Téléphone (hdg-share), ouvrir ou fermer |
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

Au touchpad (`hl.gesture`) : 3 doigts gauche/droite pour changer de bureau (sans animation), 3 doigts haut/bas pour activer/quitter le plein écran, 4 doigts haut pour ouvrir Kitty, 4 doigts bas pour fermer la fenêtre active.

## Personnalisation

| Je veux changer… | Fichier |
|:---|:---|
| Les raccourcis | `.config/hypr/binds.lua` |
| Les applications des raccourcis et les programmes au démarrage | `.config/hypr/programs.lua` |
| Le terminal | `.config/hypr/programs.lua` et `.config/quickshell/services/Programs.qml` |
| La bordure des fenêtres de l'agent IA | `.config/hypr/agent-ws.lua` |
| Mon écran (résolution, fréquence, échelle) | `.config/hypr/profiles/local.lua` (copié depuis `local.lua.example`, prioritaire sur `default.lua`) |
| Les couleurs, polices et rayons du shell | `.config/quickshell/theme/Theme.qml` |
| Le fond d'écran de départ | `.config/hypr/hyprpaper.conf` |
| Les fonds d'écran proposés et leurs accents | `.config/quickshell/wallpaper/WallpaperService.qml` (images dans `.config/hypr/picture/`) |
| Les modules de la barre et leur ordre | `.config/quickshell/bar/sections/` |
| L'écran de verrouillage et la veille | `.config/hypr/hyprlock.conf`, `.config/hypr/hypridle.conf` |
| Le sélecteur de fichiers des applications (hdg-files, sinon GTK) | `.config/xdg-desktop-portal/hyprland-portals.conf` (une fois le dossier lié, `hdg-files --set-portal` et `--unset-portal` modifient le fichier du dépôt) |
| Bash, pour cette machine seulement | `~/.bashrc.local`, hors du dépôt |
| Les variables d'environnement UWSM | `.config/uwsm/env`, `.config/uwsm/env-hyprland` |

## Documentation

| Document | Contenu |
|:---|:---|
| [Installation](install/README.md) | Options de `setup.sh`, paquets, services, gestionnaire de connexion |
| [Architecture](docs/architecture.md) | Organisation du code, données, sécurité, performances |
| [Hyprland](.config/hypr/README.md) | Fichiers Lua, écrans et scripts |
| [Barre d'état](docs/quickshell-bar.md) | Modules, actions à la souris et popups |
| [Lanceur](docs/quickshell-launcher.md) | Modes, clavier et fonctionnement |
| [Notifications et centre de contrôle](docs/quickshell-notifications.md) | Notifications, toasts et panneau |
| [Session](docs/quickshell-session.md) | Actions, inactivité, Caféine et batterie |
| [Design Verre noir](docs/quickshell-verre-noir.md) | Règles visuelles, flou et fonds d'écran |
| [Bash](docs/bash.md) | Historique, commandes et invite |
| [Mesurer la session](docs/diagnostic-lags.md) | Allumage, mémoire, et cause d'un ralentissement |
| [Changelog](CHANGELOG.md) | Historique des versions |

## Licence

Distribué sous licence MIT. Voir [LICENSE](LICENSE).
