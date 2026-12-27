#!/usr/bin/env bash
#
# Lance une application dans sa propre unité systemd, avec les mêmes réglages que `uwsm app --`, qui
# démarre d'abord Python (environ 100 ms) avant d'appeler lui aussi systemd-run.
# Un programme absent est signalé par une notification, au lieu de ne rien faire.
#
# Usage : launch-app.sh [--need <programme>] <commande> [arguments]
#   --need : programme à vérifier quand ce n'est pas la commande elle-même (« kitty -e btop »).

set -euo pipefail

need=""
if [ "${1:-}" = "--need" ]; then
  need="${2:-}"
  shift 2
fi
if [ "$#" -eq 0 ]; then
  echo "Usage : ${0##*/} [--need <programme>] <commande> [arguments]" >&2
  exit 2
fi

for program in ${need:+"$need"} "$1"; do
  if ! command -v -- "$program" >/dev/null 2>&1; then
    notify-send -a Hyprland 'Dépendance manquante' "$program est introuvable"
    exit 127
  fi
done

# Les portails lisent l'identifiant de l'application dans ce nom : app-<bureau>-<application>-<hasard>.
name="${1##*/}"
name="${name//[^A-Za-z0-9:_.-]/_}"
name="${name//-/\\x2d}"
printf -v unit 'app-Hyprland-%s-%08x.scope' "$name" "$SRANDOM"

exec systemd-run --user --scope --quiet --collect --same-dir --expand-environment=no \
  --slice=app-graphical.slice --unit="$unit" --description="${1##*/}" \
  --property=After=graphical-session.target --property=PartOf=graphical-session.target \
  -- "$@"
