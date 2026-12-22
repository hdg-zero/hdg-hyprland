#!/usr/bin/env bash
#
# Atténuation de l'écran pendant l'inactivité (hypridle) et rétablissement.
# Un marqueur dans XDG_RUNTIME_DIR indique qu'une atténuation est en cours : sans lui,
# `restore` ne fait rien, ce qui évite de rappeler une luminosité périmée.

set -euo pipefail

DIM_PERCENT=10
MARKER="${XDG_RUNTIME_DIR:-/tmp}/idle-dim.active"

dim() {
  local current max
  current="$(brightnessctl --class=backlight get)"
  max="$(brightnessctl --class=backlight max)"

  # Écran déjà plus sombre que la cible : ne pas l'éclaircir.
  if [ $((current * 100)) -le $((max * DIM_PERCENT)) ]; then
    return 0
  fi

  brightnessctl --quiet --class=backlight --save set "${DIM_PERCENT}%"
  : > "$MARKER"
}

restore() {
  [ -f "$MARKER" ] || return 0
  rm -f "$MARKER"
  brightnessctl --quiet --class=backlight --restore
}

case "${1:-}" in
  dim) dim ;;
  restore) restore ;;
  *)
    echo "Usage: $0 {dim|restore}" >&2
    exit 2
    ;;
esac
