#!/usr/bin/env bash
#
# Étape 04 : Installation et configuration du Display Manager (greetd+tuigreet, ly, sddm ou aucun).

set -euo pipefail

STEP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$STEP_DIR/../.." && pwd)"
# shellcheck source=install/lib.sh
source "$REPO_DIR/install/lib.sh"

while [ "$#" -gt 0 ]; do
  case "$1" in
    -n|--dry-run)
      DRY_RUN=1
      shift
      ;;
    --dm)
      if [ "$#" -lt 2 ]; then
        log_err "L'option --dm attend une valeur : greetd, ly, sddm ou none."
        exit 2
      fi
      DM_CHOICE="$2"
      shift 2
      ;;
    --keymap)
      if [ "$#" -lt 2 ]; then
        log_err "L'option --keymap attend une valeur (ex. fr-latin9)."
        exit 2
      fi
      CONSOLE_KEYMAP="$2"
      shift 2
      ;;
    -h|--help)
      cat <<'EOF'
Usage: 04-display-manager.sh [-n|--dry-run] [--dm greetd|ly|sddm|none] [--keymap <keymap>] [-h|--help]

Installe et active le gestionnaire de connexion sélectionné en désactivant proprement
les éventuels gestionnaires concurrents (sans couper la session graphique courante).
EOF
      exit 0
      ;;
    *)
      log_err "Option inconnue : $1"
      exit 2
      ;;
  esac
done

log_section "Étape 4/5 — Gestionnaire de connexion (Display Manager)"

case "$DM_CHOICE" in
  none)
    log_skip "Display manager inchangé (--dm none)."
    exit 0
    ;;
  greetd|ly|sddm)
    ;;
  *)
    log_err "Display manager invalide : '$DM_CHOICE' (attendu : greetd, ly, sddm ou none)."
    exit 2
    ;;
esac

require_arch_linux
require_non_root
require_sudo

KNOWN_DMS=(
  "sddm.service"
  "gdm.service"
  "lightdm.service"
  "greetd.service"
  "lxdm.service"
  "lemurs.service"
  "ly@tty1.service"
  "ly@tty2.service"
)

disable_other_dms() {
  local keep_unit="$1"
  local unit
  for unit in "${KNOWN_DMS[@]}"; do
    if [ "$unit" = "$keep_unit" ]; then
      continue
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      continue
    fi
    if systemctl is-enabled --quiet "$unit" 2>/dev/null; then
      log_info "Désactivation de l'ancien display manager : $unit"
      run_sudo systemctl disable "$unit"
    fi
  done
  if [ "$DRY_RUN" -eq 1 ]; then
    log_dry "désactivation de tout display manager concurrent différent de $keep_unit"
  fi
}

check_console_keymap() {
  if [ -n "$CONSOLE_KEYMAP" ]; then
    log_info "Configuration du clavier console (TTY) : $CONSOLE_KEYMAP"
    run_sudo localectl set-keymap "$CONSOLE_KEYMAP"
    return 0
  fi

  if [ -f /etc/vconsole.conf ] && grep -q '^KEYMAP=' /etc/vconsole.conf; then
    local current_km
    current_km="$(grep '^KEYMAP=' /etc/vconsole.conf | head -n 1)"
    log_ok "Clavier console déjà défini ($current_km)."
  else
    log_warn "Aucun KEYMAP défini dans /etc/vconsole.conf."
    log_warn "Pour un clavier AZERTY dans le TTY/greeter, exécutez : sudo localectl set-keymap fr-latin9"
  fi
}

TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

case "$DM_CHOICE" in
  greetd)
    log_info "Installation de greetd et greetd-tuigreet..."
    run_sudo pacman -S --needed --noconfirm greetd greetd-tuigreet

    GREETD_CONF="/etc/greetd/config.toml"
    GREETD_CONTENT='# Managed by hdg-hyprland
[terminal]
vt = 1

[default_session]
command = "tuigreet --time --asterisks --remember --remember-user-session --sessions /usr/share/wayland-sessions --cmd '\''uwsm start -- hyprland.desktop'\''"
user = "greeter"
'

    if [ "$DRY_RUN" -eq 1 ]; then
      log_dry "sauvegarde éventuelle de $GREETD_CONF -> ${GREETD_CONF}.bak.${TIMESTAMP}"
      log_dry "écriture de $GREETD_CONF (tuigreet + uwsm start -- hyprland.desktop)"
      log_dry "sudo mkdir -p /var/cache/tuigreet && sudo chown greeter:greeter /var/cache/tuigreet && sudo chmod 0750 /var/cache/tuigreet"
    else
      if [ -f "$GREETD_CONF" ] && ! grep -q '^# Managed by hdg-hyprland' "$GREETD_CONF"; then
        sudo cp "$GREETD_CONF" "${GREETD_CONF}.bak.${TIMESTAMP}"
        log_ok "Sauvegarde créée : ${GREETD_CONF}.bak.${TIMESTAMP}"
      fi
      sudo mkdir -p /etc/greetd
      printf '%s' "$GREETD_CONTENT" | sudo tee "$GREETD_CONF" >/dev/null
      log_ok "Configuration écrite : $GREETD_CONF"

      sudo mkdir -p /var/cache/tuigreet
      sudo chown greeter:greeter /var/cache/tuigreet
      sudo chmod 0750 /var/cache/tuigreet
      log_ok "Cache tuigreet configuré (/var/cache/tuigreet)."
    fi

    disable_other_dms "greetd.service"
    run_sudo systemctl enable greetd.service
    check_console_keymap
    log_ok "greetd + tuigreet activé (effectif au prochain redémarrage)."
    ;;

  ly)
    log_info "Installation de ly..."
    run_sudo pacman -S --needed --noconfirm ly

    disable_other_dms "ly@tty2.service"
    if [ "$DRY_RUN" -eq 1 ]; then
      log_dry "sudo systemctl disable getty@tty2.service"
    elif systemctl is-enabled --quiet getty@tty2.service 2>/dev/null; then
      run_sudo systemctl disable getty@tty2.service
    fi
    run_sudo systemctl enable ly@tty2.service
    check_console_keymap
    log_ok "ly@tty2.service activé (effectif au prochain redémarrage)."
    ;;

  sddm)
    log_info "Installation de sddm..."
    run_sudo pacman -S --needed --noconfirm sddm

    disable_other_dms "sddm.service"
    run_sudo systemctl enable sddm.service
    log_ok "sddm.service activé (effectif au prochain redémarrage)."
    ;;
esac
