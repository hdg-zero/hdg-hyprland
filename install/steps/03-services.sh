#!/usr/bin/env bash
#
# Étape 03 : Activation idempotente des services systemd, caches polices et dossiers XDG.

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
    -h|--help)
      cat <<'EOF'
Usage: 03-services.sh [-n|--dry-run] [-h|--help]

Active de façon idempotente les services système et utilisateur requis par
hdg-hyprland, met à jour le cache des polices et prépare les dossiers XDG.
EOF
      exit 0
      ;;
    *)
      log_err "Option inconnue : $1"
      exit 2
      ;;
  esac
done

log_section "Étape 3/5 — Services systemd & environnement utilisateur"

require_arch_linux
require_non_root
require_sudo

unit_exists() {
  local scope="$1"
  local unit="$2"
  if [ "$scope" = "user" ]; then
    systemctl --user cat "$unit" >/dev/null 2>&1
  else
    systemctl cat "$unit" >/dev/null 2>&1
  fi
}

enable_system_service() {
  local unit="$1"
  local mode="${2:-boot}"

  if [ "$DRY_RUN" -eq 1 ]; then
    if [ "$mode" = "now" ]; then
      log_dry "sudo systemctl enable --now $unit (si présent et non static/enabled)"
    else
      log_dry "sudo systemctl enable $unit (si présent et non static/enabled)"
    fi
    return 0
  fi

  if ! unit_exists system "$unit"; then
    log_skip "Unité système absente : $unit"
    return 0
  fi

  local state
  state="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
  case "$state" in
    enabled|enabled-runtime|static|alias)
      log_ok "Service système déjà prêt ($state) : $unit"
      return 0
      ;;
  esac

  if [ "$mode" = "now" ] && ! systemctl is-active --quiet "$unit"; then
    run_sudo systemctl enable --now "$unit"
  else
    run_sudo systemctl enable "$unit"
  fi
  log_ok "Service système activé : $unit"
}

enable_user_service() {
  local unit="$1"

  if [ "$DRY_RUN" -eq 1 ]; then
    log_dry "systemctl --user enable $unit (si le bus utilisateur est accessible)"
    return 0
  fi

  if ! unit_exists user "$unit"; then
    log_skip "Unité utilisateur absente : $unit"
    return 0
  fi

  local state
  state="$(systemctl --user is-enabled "$unit" 2>/dev/null || true)"
  case "$state" in
    enabled|enabled-runtime|static|alias)
      log_ok "Service utilisateur déjà prêt ($state) : $unit"
      return 0
      ;;
  esac

  run_cmd systemctl --user enable "$unit"
  log_ok "Service utilisateur activé : $unit"
}

# NetworkManager est activé sans --now pour ne pas couper une connexion active (systemd-networkd/iwd).
enable_system_service "NetworkManager.service" "boot"
# hdg-bluetooth remplace bluetoothd : un seul des deux peut tenir le contrôleur et le nom org.bluez.
# BlueZ reste installé, pour y revenir en deux commandes.
if [ "$DRY_RUN" -eq 1 ] || unit_exists system "hdg-bluetooth.service"; then
  if [ "$DRY_RUN" -eq 1 ] || unit_exists system "bluetooth.service"; then
    run_sudo systemctl disable --now bluetooth.service
  fi
  enable_system_service "hdg-bluetooth.service" "now"
else
  enable_system_service "bluetooth.service" "now"
fi
# upower.service est static (activé via D-Bus) sur Arch : auto-ignoré proprement.
enable_system_service "upower.service" "boot"

# Services optionnels activés s'ils ont été installés.
if [ "$DRY_RUN" -eq 1 ] || unit_exists system "earlyoom.service"; then
  enable_system_service "earlyoom.service" "now"
fi
if [ "$DRY_RUN" -eq 1 ] || unit_exists system "mullvad-daemon.service"; then
  enable_system_service "mullvad-daemon.service" "now"
fi

USER_SERVICES=(
  "hdg-bluetooth-agent.service"
  "hdg-disk-agent.service"
  "hdg-share-agent.service"
  "hypridle.service"
  "hyprpaper.service"
  "hyprpolkitagent.service"
  "pipewire.socket"
  "pipewire-pulse.socket"
  "wireplumber.service"
)

if [ "$DRY_RUN" -eq 1 ] || systemctl --user show-environment >/dev/null 2>&1; then
  for unit in "${USER_SERVICES[@]}"; do
    enable_user_service "$unit"
  done
else
  log_warn "Bus systemd utilisateur indisponible. À exécuter après connexion dans votre session :"
  for unit in "${USER_SERVICES[@]}"; do
    log_warn "  systemctl --user enable $unit"
  done
fi

if command -v fc-cache >/dev/null 2>&1 || [ "$DRY_RUN" -eq 1 ]; then
  log_info "Rafraîchissement du cache des polices..."
  run_cmd fc-cache -f
fi

if command -v xdg-user-dirs-update >/dev/null 2>&1 || [ "$DRY_RUN" -eq 1 ]; then
  log_info "Initialisation des dossiers XDG utilisateur..."
  run_cmd xdg-user-dirs-update
fi

PICTURES_DIR="$(xdg-user-dir PICTURES 2>/dev/null || printf '%s' "$HOME/Pictures")"
SCREENSHOT_DIR="$PICTURES_DIR/Screenshots"
run_cmd mkdir -p "$SCREENSHOT_DIR" "$HOME/.local/bin"

if command -v hdg-files >/dev/null 2>&1 || [ "$DRY_RUN" -eq 1 ]; then
  log_info "hdg-files devient le gestionnaire de fichiers par défaut..."
  run_cmd hdg-files --set-default || log_warn "À relancer dans la session : hdg-files --set-default"
fi

if command -v gsettings >/dev/null 2>&1 && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
  log_info "Application du thème sombre GTK (prefer-dark)..."
  run_cmd gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true
fi

log_ok "Services et environnement utilisateur configurés."
