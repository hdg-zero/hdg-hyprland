#!/usr/bin/env bash
#
# Déploiement idempotent par liens symboliques de hdg-hyprland vers $HOME.

set -euo pipefail

DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [-n|--dry-run] [-h|--help]

Lie de façon idempotente les configurations de hdg-hyprland dans ~/.config et ~/.bashrc.
Les fichiers ou dossiers existants (hors liens symboliques) sont sauvegardés en .bak.<timestamp>.

Options:
  -n, --dry-run   Simule les opérations sans modifier $HOME
  -h, --help      Affiche cette aide
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -n|--dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Option inconnue : $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

link_item() {
  local src="$1"
  local dest="$2"

  if [ ! -e "$src" ]; then
    printf '  [ERREUR]   source introuvable : %s\n' "$src" >&2
    return 1
  fi

  local src_real
  src_real="$(readlink -f "$src")"

  if [ -L "$dest" ] && [ "$(readlink -f "$dest" 2>/dev/null || true)" = "$src_real" ]; then
    printf '  [OK]       déjà lié : %s -> %s\n' "$dest" "$src"
    return 0
  fi

  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    local backup="${dest}.bak.${TIMESTAMP}"
    if [ "$DRY_RUN" -eq 1 ]; then
      printf '  [DRY-RUN]  sauvegarde : %s -> %s\n' "$dest" "$backup"
    else
      mv "$dest" "$backup"
      printf '  [BACKUP]   %s -> %s\n' "$dest" "$backup"
    fi
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    printf '  [DRY-RUN]  lien : %s -> %s\n' "$dest" "$src"
  else
    mkdir -p "$(dirname "$dest")"
    ln -sfn "$src" "$dest"
    printf '  [LIÉ]      %s -> %s\n' "$dest" "$src"
  fi
}

echo "=== Installation hdg-hyprland ==="
if [ "$DRY_RUN" -eq 1 ]; then
  echo "(Mode simulation --dry-run : aucune modification effectuée)"
fi
echo ""

for dir in hypr kitty quickshell uwsm; do
  link_item "$REPO_DIR/.config/$dir" "$CONFIG_DIR/$dir"
done

link_item "$REPO_DIR/.config/starship.toml" "$CONFIG_DIR/starship.toml"
link_item "$REPO_DIR/.bashrc" "$HOME/.bashrc"

echo ""
echo "=== Terminé ==="
echo "Pense à vérifier tes dépendances avec :"
echo "  $REPO_DIR/.config/hypr/scripts/check-dependencies.sh"
