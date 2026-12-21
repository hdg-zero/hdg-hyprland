#!/usr/bin/env bash
#
# Étape 01 : Pré-contrôles Arch/réseau/sudo, base-devel/git et bootstrap idempotent de yay.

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
Usage: 01-yay.sh [-n|--dry-run] [-h|--help]

Vérifie l'environnement Arch Linux, installe base-devel et git, puis bootstrap
l'assistant AUR yay (yay-bin sur x86_64/aarch64) de façon idempotente.
EOF
      exit 0
      ;;
    *)
      log_err "Option inconnue : $1"
      exit 2
      ;;
  esac
done

log_section "Étape 1/5 — Prérequis Arch & yay"

require_arch_linux
require_non_root
require_sudo
require_network

log_info "Synchronisation des dépôts et installation de base-devel et git..."
run_sudo pacman -Syu --needed --noconfirm base-devel git

if [ "$SKIP_AUR" -eq 1 ]; then
  log_skip "Bootstrap de yay ignoré (--skip-aur)."
  exit 0
fi

if command -v yay >/dev/null 2>&1; then
  log_ok "yay est déjà installé ($(command -v yay))."
  exit 0
fi

arch="$(uname -m)"
case "$arch" in
  x86_64|aarch64)
    aur_pkg="yay-bin"
    ;;
  *)
    aur_pkg="yay"
    ;;
esac

if [ "$DRY_RUN" -eq 1 ]; then
  log_dry "mktemp -d -> git clone https://aur.archlinux.org/${aur_pkg}.git -> makepkg -si --noconfirm"
  exit 0
fi

BUILD_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$BUILD_DIR"
}
trap cleanup EXIT

log_info "Clonage et installation de ${aur_pkg} depuis l'AUR..."
git clone --depth 1 "https://aur.archlinux.org/${aur_pkg}.git" "$BUILD_DIR/$aur_pkg"
(
  cd "$BUILD_DIR/$aur_pkg"
  makepkg -si --noconfirm
)
log_ok "yay installé avec succès."
