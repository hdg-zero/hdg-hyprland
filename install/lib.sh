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

# Installe le paquet publié dans la dernière version GitHub d'un outil hdg-zero, seulement si sa somme
# de contrôle est bonne. Retourne 1 en cas d'échec : l'appelant décide de la suite.
install_release_pkg() {
  local name="$1" pkg_file="$2"
  local base_url="https://github.com/hdg-zero/$name/releases/latest/download"

  if command -v pacman >/dev/null 2>&1 && pacman -Q "$name" >/dev/null 2>&1; then
    log_ok "$name est déjà installé."
    return 0
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    log_dry "curl $base_url/{$pkg_file,SHA256SUMS} -> sha256sum --check"
    run_sudo pacman -U --needed --noconfirm "$pkg_file"
    return 0
  fi

  log_info "Téléchargement de $name..."
  local download_dir status=0
  download_dir="$(mktemp -d)" || return 1
  if ! curl -fsSL --retry 3 --output-dir "$download_dir" --remote-name-all \
    "$base_url/$pkg_file" "$base_url/SHA256SUMS"; then
    log_warn "Échec du téléchargement de $name."
    status=1
  # Seule la ligne du paquet compte : son absence de SHA256SUMS est aussi un échec.
  elif ! (cd "$download_dir" && grep -E "^[0-9a-f]{64} [ *]${pkg_file//./\\.}\$" SHA256SUMS | sha256sum --check --status); then
    log_warn "Somme de contrôle de $name incorrecte : paquet non installé."
    status=1
  elif ! run_sudo pacman -U --needed --noconfirm "$download_dir/$pkg_file"; then
    status=1
  fi
  rm -rf "$download_dir"
  return "$status"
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
