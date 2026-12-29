# Installation automatisée sur Arch Linux

[`setup.sh`](../setup.sh) déploie hdg-hyprland sur une machine Arch Linux installée, connectée au réseau, avec un utilisateur disposant de `sudo`. L'installation d'Arch elle-même est hors périmètre.

Chaque étape peut être relancée : ce qui est déjà en place est ignoré.

## Arborescence

```text
setup.sh                          # Point d'entrée (assistant interactif + options CLI)
install/
├── README.md                     # Ce guide
├── lib.sh                        # Fonctions communes (logs, prompts, --dry-run, vérifs Arch/sudo/réseau, dépôt [hdg])
├── hdg.asc                       # Clé publique du dépôt pacman [hdg]
├── packages/
│   ├── official-core.txt         # Socle pacman obligatoire
│   ├── optional-desktop.txt      # Outils bureau optionnels (starship, btop, etc.)
│   ├── optional-apps.txt         # Applications optionnelles (bitwarden, mullvad-vpn, etc.)
│   ├── hdg-tools.txt             # Applications hdg facultatives, du dépôt [hdg]
│   └── aur.txt                   # Paquets AUR supplémentaires installés via yay
└── steps/
    ├── 01-yay.sh                 # Pré-contrôles Arch + base-devel/git + bootstrap idempotent de yay
    ├── 02-packages.sh            # Paquets officiels, dépôt [hdg] et ses applications, AUR, selon la sélection
    ├── 03-services.sh            # Services système & utilisateur, fc-cache, dossiers XDG
    ├── 04-display-manager.sh     # Installation & config du display manager (greetd/tuigreet, ly, sddm)
    └── 05-dotfiles.sh            # Liens symboliques idempotents vers ~/.config et ~/.bashrc (backups .bak.*)
```

## Utilisation

### Assistant

Toutes les questions sont posées au démarrage (outils bureau optionnels, applications optionnelles, agent-ws, display manager, clavier console AZERTY si absent), suivies d'un récapitulatif et d'une confirmation avant toute exécution :

```bash
./setup.sh --dry-run   # simulation sans modification système
./setup.sh             # installation complète interactive
```

### Sans questions, ou une seule étape

```bash
# Installation minimale (socle obligatoire + yay + services + dotfiles, display manager inchangé)
./setup.sh --minimal

# Installation standard (socle + outils bureau optionnels + greetd/tuigreet)
./setup.sh --yes

# Variantes avec surcharges explicites
./setup.sh --yes --with-optional-apps --dm greetd --keymap fr-latin9
./setup.sh --yes --no-optional-desktop --dm ly --skip-aur
./setup.sh --yes --with-agent-ws

# Exécuter une seule étape
./setup.sh --only dotfiles
./setup.sh --only dotfiles --dry-run
./setup.sh --only packages
./setup.sh --only packages --with-agent-ws   # ajouter agent-ws à un bureau déjà installé
./setup.sh --only services
./setup.sh --only dm --dm greetd
./setup.sh --only yay
```

## Catalogues de paquets

| Fichier | Dépôt | Inclus par défaut | Contenu |
| :--- | :--- | :--- | :--- |
| `packages/official-core.txt` | `core` / `extra` | Toujours | Hyprland, UWSM, Quickshell, hypridle/lock/paper/polkitagent/shot, portails Wayland, PipeWire/WirePlumber, UPower, NetworkManager, BlueZ, Kitty, `wl-clipboard`, `cliphist`, `brightnessctl`, `playerctl`, polices `Inter` / `JetBrainsMono Nerd Font` / `noto-fonts-emoji`, icônes `adwaita-icon-theme`, `bat`, `eza`, `fd`, `ripgrep`. |
| `packages/optional-desktop.txt` | `extra` | Oui en mode `--yes` / question au démarrage | `starship`, `btop`, `hyprsunset`, `earlyoom`, `gvfs` (partages réseau dans hdg-files). |
| `packages/hdg-tools.txt` | `hdg` | Avec les outils bureau optionnels | `hdg-files`, `hdg-disk`, `hdg-nm`, `hdg-bluetooth`, `hdg-share`. |
| `packages/optional-apps.txt` | `extra` | Non (question au démarrage) | `bitwarden`, `mullvad-vpn`, `imagemagick`, `ghostscript`. |
| `packages/aur.txt` | AUR (`yay`) | Si non vide et sans `--skip-aur` | Vide par défaut (`quickshell` et `mullvad-vpn` étant désormais dans `extra`). Ajouter un paquet par ligne pour étendre l'installation. |

`hdg-audio` n'est dans aucun catalogue : les touches de volume l'appellent, il est donc installé dans tous les modes.

Avec `--minimal`, les outils facultatifs manquent mais leurs raccourcis existent : ils affichent « Dépendance manquante ».

### Dépendances des applications hdg

Les six applications ont la même base, déjà installée avec le socle : `quickshell`, `qt6-declarative`, `inter-font` et `ttf-jetbrains-mono-nerd`. Aucune n'utilise GTK.

| Application | Dépendances propres | Paquet | Ajout au socle | Facultatif, à installer au besoin |
| :--- | :--- | ---: | ---: | :--- |
| hdg-files 0.4.0 | `libarchive`, `qt6-svg`, `shared-mime-info` | 7,0 Mio | 7,0 Mio | `gvfs` (réseau), `gvfs-smb` (Windows), `gvfs-mtp` (Android), `bubblewrap` et `ffmpegthumbnailer` (vignettes) |
| hdg-disk 0.7.0 | `udisks2`, `polkit`, `pacman-contrib`, `xdg-utils` | 21,1 Mio | 39,8 Mio | `btrfs-progs`, `snapper`, `czkawka-gui` |
| hdg-share 0.2.0 | `networkmanager`, `xdg-desktop-portal` | 5,1 Mio | 5,1 Mio | |
| hdg-nm 0.3.0 | `networkmanager` | 2,3 Mio | 2,3 Mio | `polkit` |
| hdg-bluetooth 0.1.1 | `dbus`, `systemd` | 6,7 Mio | 6,7 Mio | `pipewire-audio`, `wireplumber`, `xdg-utils` |
| hdg-audio 0.1.0 | `pipewire`, `wireplumber` | 1,2 Mio | 1,2 Mio | `pipewire-pulse` |
| **Les six** | | **43,3 Mio** | **62,1 Mio** | `gvfs` ajoute 17,2 Mio |
| agent-ws 2.0.0 (sur demande) | `podman`, `distrobox`, `sudo`, `python` | 0,1 Mio | 319 Mio | `git` |

Tailles installées, relevées le 29 décembre 2026. « Ajout au socle » compte l'application et les paquets que `official-core.txt` n'apporte pas déjà : surtout `udisks2` pour hdg-disk, `podman` pour agent-ws. Pour vérifier sur un poste : `pactree -d1 hdg-files` (paquet `pacman-contrib`).

### Dépôt pacman `[hdg]`

Les applications hdg viennent de [hdg-pacman](https://github.com/hdg-zero/hdg-pacman), un dépôt signé pour x86_64. S'il n'est pas déjà dans `/etc/pacman.conf`, `02-packages.sh` :

1. vérifie que le dépôt répond, sinon rien n'est modifié ;
2. ajoute la clé `install/hdg.asc` à pacman et la signe localement ;
3. sauvegarde `/etc/pacman.conf` en `.bak.<date>`, puis ajoute la section `[hdg]` à la fin, donc après les dépôts officiels ;
4. lance `pacman -Syu`, car Arch ne prend pas en charge une synchronisation sans mise à jour complète.

Un échec est signalé sans interrompre la suite. `./setup.sh --only packages` réessaie, et ajoute aussi le dépôt à un bureau installé avant lui. Un paquet construit à la main est ensuite mis à jour comme les autres.

Pour retirer le dépôt, supprimer la section `[hdg]` de `/etc/pacman.conf`, puis la clé :

```bash
sudo pacman-key --delete 1046E7E90E8E616914F6F906E526E56568F21A1E
```

### agent-ws

[agent-ws](https://github.com/hdg-zero/agent-ws) (compte Linux et conteneur séparés pour les agents IA) vient du même dépôt, mais reste facultatif : aucun mode ne l'installe sans `--with-agent-ws` ou une réponse « oui » à sa question, dont la réponse par défaut est « non ». Son paquet n'apporte que les commandes. Pour créer le compte et le conteneur, puis activer la bordure des fenêtres de l'agent :

```bash
agent-ws setup      # interactif, demande sudo
hyprctl reload      # dans la session Hyprland
```

## Gestionnaire de connexion (Display Manager)

L'étape `04-display-manager.sh` désactive proprement les éventuels display managers concurrents (sans couper la session graphique courante) avant d'activer celui choisi :

- **`greetd` + `tuigreet` (recommandé)** :
  - Écrit `/etc/greetd/config.toml` (avec sauvegarde `.bak.<timestamp>` si un fichier non géré existe déjà).
  - Configure `tuigreet` avec `--time --asterisks --remember --remember-user-session --sessions /usr/share/wayland-sessions --cmd 'uwsm start -- hyprland.desktop'`.
  - Crée `/var/cache/tuigreet` (`greeter:greeter`, mode `0750`) pour mémoriser l'utilisateur et la session.
- **`ly`** : active `ly@tty2.service` et désactive `getty@tty2.service`.
- **`sddm`** : active `sddm.service`.
- **`none`** : ne modifie pas le display manager en place.

> **Clavier AZERTY sur TTY / `tuigreet` / `ly` :** le `kb_layout` de Hyprland ne s'applique pas dans le TTY. Utiliser `--keymap fr-latin9` (ou répondre oui à l'assistant) si `/etc/vconsole.conf` ne définit pas encore `KEYMAP=`.

## Services systemd activés

L'étape `03-services.sh` ignore les unités déjà `enabled`, `enabled-runtime`, `static` ou absentes :

- **Système :** `NetworkManager.service` (activé sans `--now` pour éviter de couper une session réseau active), `hdg-bluetooth.service` s'il est installé (il remplace alors `bluetooth.service`, désactivé ; BlueZ reste installé pour y revenir) ou sinon `bluetooth.service`, `upower.service` (ignoré si `static` car activé par D-Bus), et conditionnellement `earlyoom.service` et `mullvad-daemon.service`.
- **Utilisateur** (si le bus `systemctl --user` est joignable) : `hdg-bluetooth-agent.service`, `hdg-disk-agent.service` (montage automatique, facultatif : ignoré si [hdg-disk](https://github.com/hdg-zero/hdg-disk) 0.6.0+ n'est pas installé), `hdg-share-agent.service` (échanges avec le téléphone, facultatif : rien n'écoute avant le choix d'un réseau), `hyprpolkitagent.service`, `hypridle.service`, `hyprpaper.service`, `pipewire.socket`, `pipewire-pulse.socket`, `wireplumber.service`.
- **Environnement :** `hdg-files --set-default` (ouverture des dossiers), `fc-cache -f`, `xdg-user-dirs-update`, création du sous-dossier `Screenshots` dans le dossier Images XDG (`xdg-user-dir PICTURES`) et `$HOME/.local/bin`, ainsi que `color-scheme = 'prefer-dark'` côté GTK si D-Bus est actif.

## Sélecteur de fichiers (portail XDG)

L'étape `05-dotfiles.sh` lie aussi `.config/xdg-desktop-portal`. Son `hyprland-portals.conf` confie les fenêtres « Ouvrir » et « Enregistrer sous » à [hdg-files](https://github.com/hdg-zero/hdg-files#sélecteur-de-fichiers) (0.2.0+), ou à GTK s'il n'est pas installé au démarrage du portail.

- Il remplace le fichier du système : garder la ligne `default`, dont dépendent la capture et le partage d'écran.
- Un dossier `~/.config/xdg-desktop-portal` existant est sauvegardé en `.bak.<timestamp>`, comme les autres.
- Une fois le dossier lié, `hdg-files --set-portal` et `--unset-portal` modifient le fichier du dépôt.
- `hdg-files-portal.service` est lancé par D-Bus à la demande : ne pas l'activer.

Pour appliquer un changement, hors partage d'écran : `systemctl --user restart xdg-desktop-portal.service`.

## Écrans

Le profil par défaut convient à tout ordinateur. Pour fixer la résolution, la fréquence ou l'échelle d'une machine :

```bash
cp .config/hypr/profiles/local.lua.example .config/hypr/profiles/local.lua
hyprctl monitors all
```

`profiles/local.lua` est ignoré par Git et prioritaire sur `profiles/default.lua`.

## Validation locale

```bash
shellcheck -x setup.sh install/lib.sh install/steps/*.sh
bash -n setup.sh install/lib.sh install/steps/*.sh
node --test tests/setup-installer.test.cjs
```

Les autres contrôles sont dans [l'architecture](../docs/architecture.md#contrôles).
