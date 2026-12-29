# Changelog

Changements visibles de chaque version. Le détail technique est dans l'historique Git.

Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/), et les versions le [versionnage sémantique](https://semver.org/lang/fr/).

## [Unreleased]

**Mise à jour d'un bureau installé**, dans cet ordre, puis fermer et rouvrir la session :

```bash
sudo pacman -Syu             # dernières versions des applications
./setup.sh --only packages   # dépôt [hdg] s'il manque, hdg-share et gvfs
./setup.sh --only services   # active hdg-share
```

<kbd>SUPER</kbd> + <kbd>D</kbd> demande hdg-disk 0.7.0 ou plus récent.

### Ajouté
- **[hdg-share](https://github.com/hdg-zero/hdg-share)** : fichiers, textes et liens échangés avec un téléphone, dans les deux sens, par LocalSend. <kbd>SUPER</kbd> + <kbd>T</kbd> ouvre ou ferme sa fenêtre, et rien ne circule avant le choix d'un réseau.
- **Session de l'agent IA dans la barre**, si agent-ws est configuré : une icône et une popup, qui donne l'état du conteneur et permet d'ouvrir un terminal ou de fermer la session avec `agent-stop`.

### Modifié
- **hdg-files 0.4.0 et hdg-disk 0.7.0** ont une interface Quickshell, comme les autres : plus aucune application hdg n'utilise GTK 4 ni egui. Sur un bureau neuf, hdg-files ajoute 7 Mio au lieu de 137. `gvfs`, qu'il n'exige plus, rejoint les outils bureau optionnels pour garder les partages réseau.
- **<kbd>SUPER</kbd> + <kbd>D</kbd>** ferme aussi hdg-disk, comme les raccourcis des autres outils.
- **Applications hdg installées par pacman**, depuis le dépôt signé [hdg-pacman](https://github.com/hdg-zero/hdg-pacman) que l'installateur ajoute à `/etc/pacman.conf`. `sudo pacman -Syu` les met à jour avec le système. Plus rien n'est compilé à l'installation, Rust n'est donc plus nécessaire.
- **Applications lancées environ 100 ms plus vite** : les raccourcis, la barre et le lanceur appellent `systemd-run` par `launch-app.sh`, au lieu de `uwsm app` qui démarre d'abord Python.
- **Kitty** ne surveille plus `kitty.conf`, ce qui économise un processus d'environ 20 Mo par fenêtre. <kbd>Ctrl</kbd> + <kbd>Maj</kbd> + <kbd>F5</kbd> relit la configuration.

### Corrigé
- **Toasts** : la jauge de durée s'écoule sans à-coups, et la carte ne change plus de côté quand le pointeur passe par la barre pour l'atteindre.
- **Bordure de l'agent IA** absente quand `agent-ia-enter` ou `ai` était lancé dans un terminal déjà ouvert. `.bashrc` marque la fenêtre Kitty au lancement et retire la marque à la fin.

## [v0.3.1] - 2026-12-27

Correctifs, documentation réécrite et intégration facultative d'agent-ws.

**Mise à jour depuis v0.3.0** : `git pull`, puis redémarrer la session. LM Studio demande une ligne en plus, voir ci-dessous.

### Ajouté
- **[agent-ws](https://github.com/hdg-zero/agent-ws), facultatif** : compte Linux et conteneur séparés pour les agents IA. <kbd>SUPER</kbd> + <kbd>A</kbd> ouvre leur terminal, et leurs fenêtres ont une bordure ambre. Installé seulement avec `--with-agent-ws` ou une réponse « oui » à l'assistant ; sans lui, le bureau est inchangé.
- **`measure-session.sh`** : rapport sur l'allumage, la mémoire et la réactivité de la session ([mode d'emploi](docs/diagnostic-lags.md)).
- **`~/.bashrc.local`** : réglages Bash propres à la machine, hors du dépôt.

### Modifié
- **Veille après 15 min sur batterie**, toujours 60 min sur secteur.
- **LM Studio** n'est plus dans le `PATH` de `.bashrc` : ajouter `export PATH="$PATH:$HOME/.lmstudio/bin"` à `~/.bashrc.local` si nécessaire.
- **Documentation** réécrite et vérifiée face au code. Les maquettes et les documents de conception d'une palette abandonnée sont retirés.
- **Changelog** condensé.

### Corrigé
- **Programme absent** : le raccourci ou le clic l'indique par une notification, au lieu de ne rien faire. L'avertissement n'apparaît plus à tort quand le programme se ferme avec une erreur.
- **Émojis** écrits en entités HTML dans les notifications.
- **Kitty** : style des onglets, ignoré à cause d'un nom d'option erroné.
- **Bash** : `PROMPT_COMMAND` n'est plus exportée, ce qui provoquait des erreurs dans un Bash enfant sans `.bashrc`.

### Sécurité
- **Textes venus d'autres programmes** (titres de médias et de fenêtres, noms de réseaux) affichés sans interpréter le HTML. Une balise d'image pouvait déclencher une requête réseau.
- **Presse-papiers et bloc-notes** : le contenu copié ne passe plus par les arguments d'une commande, lisibles par les autres comptes de la machine.

### Supprimé
- `scripts/caffeine.sh` et le fichier d'état associé, que plus rien n'utilisait.
- `jq` des outils optionnels : rien dans le dépôt ne l'appelle.

## [v0.3.0] - 2026-12-26

Design Verre noir, applications hdg et installateur.

**Mise à jour d'une installation existante :**

```bash
./setup.sh --only dotfiles

# Services supervisés par systemd : sans eux, ni verrouillage automatique ni fond d'écran
systemctl --user enable hypridle.service hyprpaper.service

# hdg-files : ouverture des dossiers et sélecteur de fichiers (hors partage d'écran)
hdg-files --set-default
systemctl --user restart xdg-desktop-portal.service

# hdg-bluetooth à la place de BlueZ
sudo systemctl disable --now bluetooth && sudo systemctl enable --now hdg-bluetooth
systemctl --user enable --now hdg-bluetooth-agent

# hdg-disk à la place d'udiskie
pkill -x udiskie
systemctl --user enable --now hdg-disk-agent.service
```

### Ajouté
- **Applications hdg** : [hdg-files](https://github.com/hdg-zero/hdg-files), [hdg-nm](https://github.com/hdg-zero/hdg-nm), [hdg-bluetooth](https://github.com/hdg-zero/hdg-bluetooth), [hdg-disk](https://github.com/hdg-zero/hdg-disk) et [hdg-audio](https://github.com/hdg-zero/hdg-audio), avec leurs raccourcis et leur installation.
- **Installateur `setup.sh`** pour Arch Linux : assistant interactif, modes non interactifs, simulation et étapes séparées.
- **Lanceur** : calculatrice (`=`), fenêtres ouvertes (`@`) et presse-papiers (`:`).
- **Barre** : historique du presse-papiers, tray regroupé dans une pastille, sorties audio et détails de la batterie.
- **Centre de contrôle** : fonds d'écran, profils d'écran et thème Noir mat.
- **OSD** pour le volume, le micro et la luminosité.
- **Alertes de batterie** à 20 % et 10 %.
- **Raccourcis** : plein écran, orientation du split, changement d'écran ; bureaux en AZERTY et en QWERTY.
- **Écrans** : profil générique et profil local ignoré par Git ; configuration rechargée quand plus aucun écran n'est actif.
- **[Site du projet](https://hdg-zero.github.io/hdg-hyprland/)**, tests automatiques et contrôle de QML dans la CI.

### Modifié
- **Design Verre noir** pour tout le shell, Kitty et Starship, avec la police Inter et sept fonds d'écran 4K.
- **Versions minimales** : Hyprland 0.57 et Quickshell 0.3.2.
- **Raccourcis du shell** transmis par Hyprland, sans lancer de processus.
- **Touches de volume** : hdg-audio à la place de `wpctl`, qui effaçait la balance.
- **Gestes du touchpad** gérés par Hyprland, sans script externe.
- **Performances** : une seule minuterie de métriques, suspendue pendant l'inactivité ; lectures asynchrones ; listes mises à jour sans être recréées ; historique des notifications limité à 100 entrées.
- **Confirmation en deux clics** pour déconnecter, redémarrer, éteindre, vider le presse-papiers et effacer le bloc-notes.

### Supprimé
- Menu de session plein écran et son raccourci <kbd>SUPER</kbd> + <kbd>M</kbd>.
- Popups du processeur, de la mémoire, de la luminosité et de Caféine.
- Nautilus, nm-connection-editor, blueman, pavucontrol et udiskie du catalogue d'installation.

### Corrigé
- **Flash blanc en plein écran** : bascule HDR automatique de Hyprland désactivée ([discussion 16756](https://github.com/hyprwm/Hyprland/discussions/16756)).
- **Verrouillage avant la veille** garanti par `inhibit_sleep = 3`.
- **Luminosité** rétablie à une ancienne valeur après l'inactivité.
- **Veille empêchée** par n'importe quelle fenêtre en plein écran.
- **Bloc-notes** effacé s'il était modifié avant la fin de son chargement.
- **Notifications** vides, toasts orphelins, et alertes critiques masquées par Ne pas déranger.
- **Fenêtres du shell** qui changeaient d'écran avec le pointeur.
- **Molette au touchpad** : un pas par cran, et non par événement.
- **Recherche du lanceur** insensible aux accents ; applications en terminal ouvertes dans Kitty.

### Sécurité
- Historique du presse-papiers effacé à chaque verrouillage et à chaque ouverture de session.
- Gestionnaires de mots de passe exclus du partage d'écran.

## [v0.2.3] - 2026-09-05

### Ajouté
- **Mode Caféine** dans la barre, le centre de contrôle et par <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>C</kbd>.
- **Configuration Bash** versionnée.

### Corrigé
- Bloc-notes : saisie dès l'ouverture du centre de contrôle, et notes conservées.
- Changement de bureau à la molette et au clic dans la barre.

## [v0.2.2] - 2026-09-03

### Modifié
- Volume suivi par les événements de PipeWire, sans interrogation périodique.

### Corrigé
- Navigation entre les bureaux et les fenêtres depuis la barre.
- Stabilité du lanceur et des popups.

## [v0.2.1] - 2026-08-31

### Ajouté
- Mode commande du lanceur (`>`), avec les commandes les plus fréquentes.
- Fenêtres et popups créées à l'ouverture et détruites à la fermeture.

### Modifié
- Centre de contrôle placé en haut au centre.

## [v0.2.0] - 2026-08-30

Le shell passe à Quickshell.

### Ajouté
- Barre, popups, lanceur, notifications, centre de contrôle et menu de session dans une seule application Quickshell.

### Supprimé
- Waybar, SwayNC, wlogout et Rofi.

## [v0.1.1] - 2026-07-22

### Modifié
- Sens de la molette pour changer de bureau.
- `monitor.sh` n'est plus lancé à l'ouverture de la session.

## [v0.1.0] - 2026-07-22

Première version : configuration Hyprland en Lua, profils d'écran, gestes du touchpad, verrouillage avant la veille et vérification des dépendances.

[v0.3.1]: https://github.com/hdg-zero/hdg-hyprland/compare/v0.3.0...v0.3.1
[v0.3.0]: https://github.com/hdg-zero/hdg-hyprland/compare/v0.2.3...v0.3.0
[v0.2.3]: https://github.com/hdg-zero/hdg-hyprland/compare/v0.2.2...v0.2.3
[v0.2.2]: https://github.com/hdg-zero/hdg-hyprland/compare/v0.2.1...v0.2.2
[v0.2.1]: https://github.com/hdg-zero/hdg-hyprland/compare/v0.2.0...v0.2.1
[v0.2.0]: https://github.com/hdg-zero/hdg-hyprland/compare/v0.1.1...v0.2.0
[v0.1.1]: https://github.com/hdg-zero/hdg-hyprland/compare/v0.1.0...v0.1.1
[v0.1.0]: https://github.com/hdg-zero/hdg-hyprland/releases/tag/v0.1.0
