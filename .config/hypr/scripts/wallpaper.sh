#!/usr/bin/env bash
#
# Affiche une image de fond sur tous les écrans avec swaybg (~8 Mo : l'image est transmise à
# Hyprland puis libérée). Le processus vit hors du shell : le fond reste si Quickshell redémarre.
#
# Usage : wallpaper.sh <image>

set -euo pipefail

IMAGE="${1:-}"
CURRENT="${XDG_RUNTIME_DIR:-/tmp}/hdg-wallpaper"

if [ ! -r "$IMAGE" ]; then
  echo "Image introuvable : ${IMAGE:-(vide)}" >&2
  exit 1
fi

mapfile -t previous < <(pgrep -u "$(id -u)" -x swaybg || true)

# Rechargement du shell : le bon fond est déjà affiché.
if [ "${#previous[@]}" -gt 0 ] && [ "$(cat "$CURRENT" 2>/dev/null || true)" = "$IMAGE" ]; then
  exit 0
fi

uwsm app -t service -- swaybg -i "$IMAGE" -m fill
printf '%s' "$IMAGE" >"$CURRENT"

# Le nouveau fond doit être affiché avant de retirer l'ancien, sinon l'écran passe par le noir.
if [ "${#previous[@]}" -gt 0 ]; then
  sleep 1
  kill "${previous[@]}" 2>/dev/null || true
fi
