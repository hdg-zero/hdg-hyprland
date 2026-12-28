# Bash

`.bashrc` règle le shell interactif. `setup.sh` le lie dans le dossier personnel ; un fichier existant est d'abord sauvegardé.

## Historique

- 50 000 commandes en mémoire, 100 000 dans le fichier, sans doublons.
- Partagé entre les terminaux ouverts : à chaque invite, `history -a` écrit la dernière commande et `history -n` lit celles des autres.
- `PROMPT_COMMAND` n'est volontairement pas exportée : un Bash enfant sans `.bashrc` appellerait des fonctions de Starship qu'il ne connaît pas.

## Commandes

| Commande | Effet | Outil |
|:---|:---|:---|
| `ls`, `ll` | Liste avec icônes, liste détaillée | eza |
| `tree 2` | Arborescence sur deux niveaux | eza |
| `cat` | Affichage coloré, sans pagination | bat |
| `grep`, `find` | Commandes GNU inchangées, avec un rappel de `rg` et `fd` sur la sortie d'erreur | |
| `lumi 40%` | Luminosité | brightnessctl |
| `wifi-on`, `wifi-off`, `wifi-config` | Wi-Fi | nmcli, hdg-nm |
| `fix-bt` | Réinitialise un contrôleur Bluetooth figé | hdg-bluetooth |
| `agent-ia-enter`, `ai` | Commandes d'agent-ws inchangées, avec la bordure de l'agent sur la fenêtre Kitty tant qu'elles tournent | agent-ws (facultatif) |
| `convert` | ImageMagick 7 | imagemagick (facultatif) |
| `compress-pdf fichier.pdf` | Écrit `output.pdf`, allégé pour l'écran | ghostscript (facultatif) |

L'invite est celle de [Starship](../.config/starship.toml) s'il est installé, sinon `[utilisateur@machine dossier]$`.

## Réglages de la machine

`~/.bashrc.local` est lu à la fin de `.bashrc`, s'il existe. Il reçoit ce qui n'a de sens que sur un poste, comme le chemin d'un outil, et n'est pas dans le dépôt :

```bash
export PATH="$PATH:$HOME/.cargo/bin"
```

Certains installateurs ajoutent leur ligne à `.bashrc` : la déplacer dans ce fichier.

## Bluetooth figé

Un contrôleur peut cesser de répondre, le plus souvent au réveil. Redémarrer le service n'y change rien : c'est la puce qui est bloquée. [hdg-bluetooth](https://github.com/hdg-zero/hdg-bluetooth) détecte cette panne et réinitialise le contrôleur seul. `fix-bt` force l'opération, sans `sudo`, si `hdg-bluetooth.service` est actif. Pour une autre panne, `hdg-bluetooth doctor` en donne la cause.

## Appliquer et vérifier

```bash
./setup.sh --only dotfiles   # lier le fichier, avec --dry-run pour simuler
source ~/.bashrc             # l'appliquer au terminal courant
shellcheck .bashrc
```
