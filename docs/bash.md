# 🐚 Configuration Shell Bash (`.bashrc`)

Documentation technique de la configuration du shell interactif **Bash** pour l'environnement **Hyprland 0.57+ / Wayland**.

---

## 🎯 1. Rôle & Périmètre

Le fichier `.bashrc` situé à la racine du dépôt centralise les réglages du shell utilisateur interactif :
- **Portabilité & Zéro Chemin en Dur :** Utilisation stricte des variables d'environnement (`$HOME`, `$PATH`) garantissant un fonctionnement immédiat sur n'importe quel environnement.
- **Historique Persistant & Incrémental :** Historique borné (`HISTSIZE=50000`, `HISTFILESIZE=100000`), élimination des doublons (`ignoredups:erasedups`), mode ajout (`histappend`) et partage temps réel léger entre terminaux via `PROMPT_COMMAND="history -a; history -n..."` (sans relire l'intégralité du fichier à chaque invite).
- **Prompt Moderne & Ergonomique :** Initialisation sécurisée du prompt universel [Starship](../.config/starship.toml) aligné sur la palette **Verre noir**.
- **Outillage CLI Moderne :** Raccourcis et remplacements sûrs pour les équivalents Rust/modernes (`eza`, `bat --paging=never`, rappels interactifs sur `grep()` → `rg` et `find()` → `fd` sans casser la syntaxe GNU collée), raccourcis d'affichage (`lumi`), réseau (`wifi-on`, `wifi-off`, `wifi-config`) et utilitaires (`compress-pdf`, `convert`).
- **Résilience Matérielle (`fix-bt`) :** Raccourci dédié de réinitialisation bas-niveau du contrôleur Bluetooth en cas de plantage matériel ou de bug de sortie de veille.
- **Binaire Utilisateur & Outils IA :** Enrichissement du `$PATH` pour inclure `$HOME/.local/bin` et `$HOME/.lmstudio/bin` (LM Studio CLI).
- **Portail GTK :** Délégué à l'activation D-Bus/systemd (`xdg-desktop-portal-gtk.service`) ; le lancement manuel depuis `.bashrc` est désactivé pour éviter sa fermeture avec le premier terminal.

---

## 🏛️ 2. Structure & Comportement

- **`umask 0002`** et sortie immédiate si le shell n'est pas interactif (`[[ $- != *i* ]] && return`).
- **Historique temps réel :** `history -a` écrit la commande exécutée ; `history -n` ne charge que les nouvelles lignes issues des autres sessions ouvertes.
- **Fonctions de rappel `grep()` et `find()` :** affichent un discret rappel sur `stderr` uniquement en session interactive (`[ -t 2 ]`) tout en exécutant `command grep --color=auto "$@"` et `command find "$@"` pour préserver 100 % de la compatibilité POSIX/GNU.
- **`cat` :** aliasé sur `bat --paging=never` pour conserver le flux direct sans bloquer sur un pager.

---

## 🔧 3. Focus Technique : Diagnostic & Résolution Bluetooth (`fix-bt`)

### Problématique
Sur les chipsets Bluetooth Intel, Realtek ou MediaTek sous Linux, la sortie de veille (`suspend/resume`) ou la gestion agressive d'économie d'énergie USB (`autosuspend`) peut geler l'interface physique ou corrompre le firmware résident. Dans cet état, une simple relance du service utilisateur (`systemctl restart bluetooth`) redémarre le démon `bluetoothd` dans le vide sans rétablir la communication avec le contrôleur.

### Mécanisme du Correctif
L'alias `fix-bt` opère une réinitialisation étagée à double niveau :
1. **Couche Noyau / Matériel (`sudo modprobe -r btusb && sudo modprobe btusb`) :**
   - Décharge puis recharge le pilote de bus Bluetooth du noyau Linux.
   - Force un reset matériel du bus USB équivalent à un débranchement physique de la puce.
   - Recharge le firmware dans le contrôleur et réinstancie le nœud d'interface `hci0`.
2. **Couche Démon Système (`sudo systemctl restart bluetooth`) :**
   - Redémarre proprement le démon `bluetoothd` au-dessus de l'interface matérielle fraîchement réinitialisée.

---

## 🔗 4. Déploiement

Utiliser le script idempotent à la racine du dépôt :

```bash
./setup.sh --only dotfiles --dry-run   # simulation
./setup.sh --only dotfiles             # déploiement des liens symboliques (~/.config/* et ~/.bashrc)
```

Pour appliquer immédiatement les modifications dans la session courante :

```bash
source "$HOME/.bashrc"
```

---

## 🧪 5. Validation & Conformité

Conformément à la charte qualité du projet :
- **Linter Shell POSIX / Bash :** Le fichier respecte la directive `# shellcheck shell=bash` et est validé par `shellcheck` sans avertissement :
  ```bash
  shellcheck .bashrc
  bash -n .bashrc
  ```
- **Zéro Chemin en Dur :** Toutes les références vers les répertoires personnels utilisent strictement la variable dynamique `$HOME`.
