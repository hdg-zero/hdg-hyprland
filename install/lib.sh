# shellcheck shell=bash
#
# Bibliothèque partagée pour setup.sh et install/steps/*.sh.

DRY_RUN="${DRY_RUN:-0}"
INSTALL_OPTIONAL_DESKTOP="${INSTALL_OPTIONAL_DESKTOP:-0}"
INSTALL_OPTIONAL_APPS="${INSTALL_OPTIONAL_APPS:-0}"
INSTALL_AGENT_WS="${INSTALL_AGENT_WS:-0}"
SKIP_AUR="${SKIP_AUR:-0}"
DM_CHOICE="${DM_CHOICE:-greetd}"
CONSOLE_KEYMAP="${CONSOLE_KEYMAP:-}"

log_section() {
  printf '\n=== %s ===\n' "$1"
}

log_info() {
  printf '  [INFO]     %s\n' "$1"
}

log_ok() {
  printf '  [OK]       %s\n' "$1"
}

log_skip() {
  printf '  [SKIP]     %s\n' "$1"
}

log_warn() {
  printf '  [WARN]     %s\n' "$1" >&2
}

log_err() {
  printf '  [ERREUR]   %s\n' "$1" >&2
}

log_dry() {
  printf '  [DRY-RUN]  %s\n' "$1"
}

run_cmd() {
  if [ "$DRY_RUN" -eq 1 ]; then
    log_dry "$*"
    return 0
  fi
  "$@"
}

run_sudo() {
  if [ "$DRY_RUN" -eq 1 ]; then
    log_dry "sudo $*"
    return 0
  fi
  sudo "$@"
}

read_pkg_list() {
  local file="$1"
  if [ ! -f "$file" ]; then
    log_err "Catalogue de paquets introuvable : $file"
    return 1
  fi
  # Supprime les commentaires (#...), les espaces superflus et les lignes vides.
  sed -e 's/#.*$//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$file"
}

# Dépôt pacman signé des applications hdg : https://github.com/hdg-zero/hdg-pacman
PACMAN_CONF="/etc/pacman.conf"
HDG_REPO_URL="https://hdg-zero.github.io/hdg-pacman"
HDG_KEY_FINGERPRINT="1046E7E90E8E616914F6F906E526E56568F21A1E"

# Ajoute la clé (install/hdg.asc) et la section [hdg] à pacman, sauf si [hdg] y est déjà.
# Retourne 1 en cas d'échec : l'appelant décide de la suite.
add_hdg_repo() {
  local key_file="$1" arch backup
  arch="$(uname -m)"

  if pacman-conf --config "$PACMAN_CONF" --repo-list 2>/dev/null | grep -x hdg >/dev/null; then
    log_ok "Le dépôt [hdg] est déjà dans $PACMAN_CONF."
  elif [ "$DRY_RUN" -eq 1 ]; then
    log_dry "sudo pacman-key --add $key_file && sudo pacman-key --lsign-key $HDG_KEY_FINGERPRINT"
    log_dry "ajout de [hdg] à $PACMAN_CONF ($HDG_REPO_URL), avec sauvegarde"
    log_dry "sudo pacman -Syu --noconfirm"
    return 0
  else
    # Un dépôt injoignable dans pacman.conf bloquerait toutes les mises à jour du système.
    if ! curl -fsSL --retry 3 --output /dev/null "$HDG_REPO_URL/$arch/hdg.db"; then
      log_warn "Dépôt [hdg] injoignable pour $arch : $PACMAN_CONF reste inchangé."
      return 1
    fi
    log_info "Ajout du dépôt [hdg] à $PACMAN_CONF..."
    backup="$PACMAN_CONF.bak.$(date +%Y%m%d-%H%M%S)"
    sudo pacman-key --add "$key_file" \
      && sudo pacman-key --lsign-key "$HDG_KEY_FINGERPRINT" \
      && sudo cp -a "$PACMAN_CONF" "$backup" \
      && printf '\n[hdg]\nSigLevel = Required DatabaseOptional\nServer = %s\n' "$HDG_REPO_URL/\$arch" \
      | sudo tee -a "$PACMAN_CONF" >/dev/null || return 1
    log_ok "Dépôt [hdg] ajouté. Sauvegarde : $backup"
  fi

  # Base absente : la synchronisation passe par une mise à jour complète, seule prise en charge par Arch.
  if [ -z "$(pacman -Sl hdg 2>/dev/null)" ]; then
    run_sudo pacman -Syu --noconfirm || return 1
  fi
}

ask_yes_no() {
  local prompt="$1"
  local default="${2:-n}"
  local suffix="[o/N]"
  local reply

  if [ "$default" = "y" ]; then
    suffix="[O/n]"
  fi

  while true; do
    read -r -p "$prompt $suffix " reply
    reply="${reply:-}"
    case "$reply" in
      [oOyY]|[oO][uU][iI]|[yY][eE][sS]) return 0 ;;
      [nN]|[nN][oO][nN]|[nN][oO]) return 1 ;;
      "")
        if [ "$default" = "y" ]; then
          return 0
        fi
        return 1
        ;;
      *)
        printf 'Réponse invalide : veuillez saisir o (oui) ou n (non).\n'
        ;;
    esac
  done
}

require_arch_linux() {
  if [ ! -f /etc/arch-release ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      log_warn "Système non Arch Linux détecté (toléré en mode --dry-run)."
      return 0
    fi
    log_err "Ce script est prévu pour Arch Linux (/etc/arch-release introuvable)."
    return 1
  fi
  return 0
}

require_non_root() {
  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    log_err "Ne pas exécuter en tant que root (makepkg, yay, systemctl --user et les liens \$HOME requièrent un utilisateur standard avec sudo)."
    return 1
  fi
  return 0
}

require_sudo() {
  if [ "$DRY_RUN" -eq 1 ]; then
    return 0
  fi
  if ! command -v sudo >/dev/null 2>&1; then
    log_err "La commande 'sudo' est introuvable."
    return 1
  fi
  if ! sudo -v; then
    log_err "Impossible d'obtenir les privilèges sudo."
    return 1
  fi
  return 0
}

require_network() {
  if [ "$DRY_RUN" -eq 1 ]; then
    return 0
  fi
  if command -v curl >/dev/null 2>&1; then
    if curl -fsI --max-time 5 https://archlinux.org >/dev/null 2>&1; then
      return 0
    fi
  fi
  if command -v getent >/dev/null 2>&1 && getent hosts archlinux.org >/dev/null 2>&1; then
    return 0
  fi
  log_err "Aucun accès réseau vers archlinux.org détecté."
  return 1
}
