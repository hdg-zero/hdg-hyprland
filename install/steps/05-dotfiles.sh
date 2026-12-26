#!/usr/bin/env bash
#
# Étape 05 : Déploiement idempotent par liens symboliques de hdg-hyprland vers $HOME.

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
Usage: 05-dotfiles.sh [-n|--dry-run] [-h|--help]

Lie de façon idempotente les configurations de hdg-hyprland dans ~/.config et ~/.bashrc.
Les fichiers ou dossiers existants (hors liens symboliques) sont sauvegardés en .bak.<timestamp>.
EOF
      exit 0
      ;;
    *)
      log_err "Option inconnue : $1"
      exit 2
      ;;
  esac
done

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

link_item() {
  local src="$1"
  local dest="$2"

  if [ ! -e "$src" ]; then
    log_err "source introuvable : $src"
    return 1
  fi

  local src_real
  src_real="$(readlink -f "$src")"

  if [ -L "$dest" ] && [ "$(readlink -f "$dest" 2>/dev/null || true)" = "$src_real" ]; then
    log_ok "déjà lié : $dest -> $src"
    return 0
  fi

  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    local backup="${dest}.bak.${TIMESTAMP}"
    if [ "$DRY_RUN" -eq 1 ]; then
      log_dry "sauvegarde : $dest -> $backup"
    else
      mv "$dest" "$backup"
      printf '  [BACKUP]   %s -> %s\n' "$dest" "$backup"
    fi
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    log_dry "lien : $dest -> $src"
  else
    mkdir -p "$(dirname "$dest")"
    ln -sfn "$src" "$dest"
    printf '  [LIÉ]      %s -> %s\n' "$dest" "$src"
  fi
}

log_section "Étape 5/5 — Déploiement des dotfiles"
if [ "$DRY_RUN" -eq 1 ]; then
  log_info "(Mode simulation --dry-run : aucune modification effectuée)"
fi

for dir in hypr kitty quickshell uwsm xdg-desktop-portal; do
  link_item "$REPO_DIR/.config/$dir" "$CONFIG_DIR/$dir"
done

link_item "$REPO_DIR/.config/starship.toml" "$CONFIG_DIR/starship.toml"
link_item "$REPO_DIR/.bashrc" "$HOME/.bashrc"

if [ ! -f "$REPO_DIR/.config/hypr/profiles/local.lua" ]; then
  log_info "Profil d'écrans générique actif (profiles/default.lua)."
  log_info "Pour personnaliser vos moniteurs : cp .config/hypr/profiles/local.lua.example .config/hypr/profiles/local.lua"
fi
