# Installation automatisée sur Arch Linux

Ce dossier contient les scripts et catalogues de paquets orchestrés par [`setup.sh`](../setup.sh) pour déployer **hdg-hyprland** sur une machine Arch Linux vierge (post-installation : réseau actif et utilisateur standard disposant de `sudo`).

> Le provisionnement depuis l'ISO (`archinstall`) est volontairement hors périmètre.

---

## Arborescence

```text
setup.sh                          # Point d'entrée (assistant interactif + options CLI)
install/
├── README.md                     # Ce guide
├── lib.sh                        # Fonctions communes (logs, prompts, --dry-run, vérifs Arch/sudo/réseau)
├── packages/
│   ├── official-core.txt         # Socle pacman obligatoire
│   ├── optional-desktop.txt      # Outils bureau optionnels (starship, btop, etc.)
│   ├── optional-apps.txt         # Applications optionnelles (bitwarden, mullvad-vpn, etc.)
│   ├── hdg-tools.txt             # Outils hdg-zero compilés depuis leurs dépôts GitHub
│   └── aur.txt                   # Paquets AUR supplémentaires installés via yay
└── steps/
    ├── 01-yay.sh                 # Pré-contrôles Arch + base-devel/git + bootstrap idempotent de yay
    ├── 02-packages.sh            # Installation pacman, hdg-audio et agent-ws (GitHub) et yay selon la sélection
    ├── 03-services.sh            # Services système & utilisateur, fc-cache, dossiers XDG
    ├── 04-display-manager.sh     # Installation & config du display manager (greetd/tuigreet, ly, sddm)
    └── 05-dotfiles.sh            # Liens symboliques idempotents vers ~/.config et ~/.bashrc (backups .bak.*)
```

---

## Utilisation

### 1. Assistant interactif (recommandé)

Toutes les questions sont posées au démarrage (outils bureau optionnels, applications optionnelles, agent-ws, display manager, clavier console AZERTY si absent), suivies d'un récapitulatif et d'une confirmation avant toute exécution :

```bash
./setup.sh --dry-run   # simulation sans modification système
./setup.sh             # installation complète interactive
```

### 2. Modes non interactifs et ciblés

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

---

## Catalogues de paquets

| Fichier | Dépôt | Inclus par défaut | Contenu |
| :--- | :--- | :--- | :--- |
| `packages/official-core.txt` | `core` / `extra` | Toujours | Hyprland, UWSM, Quickshell, hypridle/lock/paper/polkitagent/shot, portails Wayland, PipeWire/WirePlumber, UPower, NetworkManager, BlueZ, Kitty, `wl-clipboard`, `cliphist`, `brightnessctl`, `playerctl`, polices `Inter` / `JetBrainsMono Nerd Font` / `noto-fonts-emoji`, icônes `adwaita-icon-theme`, `bat`, `eza`, `fd`, `ripgrep`. |
| `packages/optional-desktop.txt` | `extra` | Oui en mode `--yes` / question au démarrage | `starship`, `btop`, `hyprsunset`, `jq`, `earlyoom`. |
| `packages/hdg-tools.txt` | GitHub (`hdg-zero`) | Avec les outils bureau optionnels | `hdg-files`, `hdg-disk`, `hdg-nm`, `hdg-bluetooth` : construits par `makepkg` avec le `PKGBUILD` de chaque dépôt. Un outil déjà installé est ignoré ; un échec est signalé sans interrompre la suite. |
| `packages/optional-apps.txt` | `extra` | Non (question au démarrage) | `bitwarden`, `mullvad-vpn`, `imagemagick`, `ghostscript`. |
| `packages/aur.txt` | AUR (`yay`) | Si non vide et sans `--skip-aur` | Vide par défaut (`quickshell` et `mullvad-vpn` étant désormais dans `extra`). Ajoutez un paquet par ligne pour étendre l'installation. |

`hdg-audio` n'est dans aucun catalogue : hors des dépôts Arch mais obligatoire (les touches de volume l'appellent), il est installé dans tous les modes par `02-packages.sh` avec `pacman -U`, depuis sa [dernière version GitHub](https://github.com/hdg-zero/hdg-audio/releases/latest) et seulement si `SHA256SUMS` correspond. S'il est déjà installé, il est ignoré ; un échec est signalé sans interrompre la suite.

[agent-ws](https://github.com/hdg-zero/agent-ws) (compte Linux et conteneur séparés pour les agents IA) suit le même chemin, mais reste facultatif : aucun mode ne l'installe sans `--with-agent-ws` ou une réponse « oui » à sa question, dont la réponse par défaut est « non ». Son paquet n'apporte que les commandes. Pour créer le compte et le conteneur, puis activer la bordure des fenêtres de l'agent :

```bash
agent-ws setup      # interactif, demande sudo
hyprctl reload      # dans la session Hyprland
```

---

## Gestionnaire de connexion (Display Manager)

L'étape `04-display-manager.sh` désactive proprement les éventuels display managers concurrents (sans couper la session graphique courante) avant d'activer celui choisi :

- **`greetd` + `tuigreet` (recommandé)** :
  - Écrit `/etc/greetd/config.toml` (avec sauvegarde `.bak.<timestamp>` si un fichier non géré existe déjà).
  - Configure `tuigreet` avec `--time --asterisks --remember --remember-user-session --sessions /usr/share/wayland-sessions --cmd 'uwsm start -- hyprland.desktop'`.
  - Crée `/var/cache/tuigreet` (`greeter:greeter`, mode `0750`) pour mémoriser l'utilisateur et la session.
- **`ly`** : active `ly@tty2.service` et désactive `getty@tty2.service`.
- **`sddm`** : active `sddm.service`.
- **`none`** : ne modifie pas le display manager en place.

> **Clavier AZERTY sur TTY / `tuigreet` / `ly` :** le `kb_layout` de Hyprland ne s'applique pas dans le TTY. Utilisez `--keymap fr-latin9` (ou répondez oui à l'assistant) si `/etc/vconsole.conf` ne définit pas encore `KEYMAP=`.

---

## Services systemd activés

L'étape `03-services.sh` reste strictement idempotente et ignore les unités déjà `enabled`, `enabled-runtime`, `static` ou absentes :

- **Système :** `NetworkManager.service` (activé sans `--now` pour éviter de couper une session réseau active), `hdg-bluetooth.service` s'il est installé (il remplace alors `bluetooth.service`, désactivé ; BlueZ reste installé pour y revenir) ou sinon `bluetooth.service`, `upower.service` (ignoré si `static` car activé par D-Bus), et conditionnellement `earlyoom.service` et `mullvad-daemon.service`.
- **Utilisateur** (si le bus `systemctl --user` est joignable) : `hdg-bluetooth-agent.service`, `hdg-disk-agent.service` (montage automatique, facultatif : ignoré si [hdg-disk](https://github.com/hdg-zero/hdg-disk) 0.6.0+ n'est pas installé), `hyprpolkitagent.service`, `hypridle.service`, `hyprpaper.service`, `pipewire.socket`, `pipewire-pulse.socket`, `wireplumber.service`.
- **Environnement :** `hdg-files --set-default` (ouverture des dossiers), `fc-cache -f`, `xdg-user-dirs-update`, création du sous-dossier `Screenshots` dans le dossier Images XDG (`xdg-user-dir PICTURES`) et `$HOME/.local/bin`, ainsi que `color-scheme = 'prefer-dark'` côté GTK si D-Bus est actif.

---

## Sélecteur de fichiers (portail XDG)

L'étape `05-dotfiles.sh` lie aussi `.config/xdg-desktop-portal`. Son `hyprland-portals.conf` confie les fenêtres « Ouvrir » et « Enregistrer sous » à [hdg-files](https://github.com/hdg-zero/hdg-files#sélecteur-de-fichiers) (0.2.0+), ou à GTK s'il n'est pas installé au démarrage du portail.

- Il remplace le fichier du système : gardez la ligne `default`, dont dépendent la capture et le partage d'écran.
- Un dossier `~/.config/xdg-desktop-portal` existant est sauvegardé en `.bak.<timestamp>`, comme les autres.
- Une fois le dossier lié, `hdg-files --set-portal` et `--unset-portal` modifient le fichier du dépôt.
- `hdg-files-portal.service` est lancé par D-Bus à la demande : ne pas l'activer.

Pour appliquer un changement, hors partage d'écran : `systemctl --user restart xdg-desktop-portal.service`.

---

## Profils d'écrans multi-PC

Le profil versionné `.config/hypr/profiles/default.lua` est volontairement **générique** (`mode = "preferred"`, `position = "auto"`, `scale = "auto"`, `bitdepth = 8`) afin de démarrer proprement sur n'importe quel ordinateur.

Pour fixer des réglages propres à une machine :

```bash
cp .config/hypr/profiles/local.lua.example .config/hypr/profiles/local.lua
hyprctl monitors all
```

`monitors.lua` charge `profiles/local.lua` en priorité (ce fichier est ignoré par Git), puis se replie sur `profiles/default.lua`.

---

## Validation locale

```bash
shellcheck -x setup.sh install/lib.sh install/steps/*.sh
bash -n setup.sh install/lib.sh install/steps/*.sh
node --test tests/setup-installer.test.cjs
```
