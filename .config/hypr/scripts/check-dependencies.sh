#!/usr/bin/env bash

set -euo pipefail

REQUIRED_DEPS=(
  brightnessctl
  cliphist
  hypridle
  hyprland
  hyprlock
  hyprpaper
  hyprshot
  kitty
  notify-send
  pidof
  playerctl
  quickshell
  systemd-inhibit
  uwsm
  wl-copy
  wl-paste
  wpctl
  # Outils des alias du .bashrc
  bat
  eza
  fd
  rg
)

OPTIONAL_DEPS=(
  bitwarden-desktop
  btop
  hdg-bluetooth
  hdg-disk-gui
  hdg-files
  hdg-nm
  hyprsunset
  jq
  mullvad-vpn
  nmcli
  pavucontrol
  rfkill
  starship
  udiskie
)

missing_required=0
missing_optional=0

echo "=== Vérification des dépendances hdg-hyprland ==="
echo ""
echo "-- Dépendances obligatoires --"

for dep in "${REQUIRED_DEPS[@]}"; do
  if command -v "$dep" >/dev/null 2>&1; then
    printf '  [OK]       %s\n' "$dep"
  else
    printf '  [MANQUANT] %s\n' "$dep"
    missing_required=$((missing_required + 1))
  fi
done

# Services utilisateur : hyprpolkitagent est hors du PATH, et sans hypridle.service la session ne
# se verrouille plus après une période d'inactivité.
for unit in hyprpolkitagent.service hypridle.service hyprpaper.service; do
  if systemctl --user is-enabled --quiet "$unit" 2>/dev/null; then
    printf '  [OK]       %s\n' "$unit"
  else
    printf '  [MANQUANT] %s\n' "$unit (systemctl --user enable --now $unit)"
    missing_required=$((missing_required + 1))
  fi
done

# Polices du shell (design Verre noir) : Inter pour l'interface (paquet Arch officiel : inter-font),
# la Nerd Font pour les icônes.
for font in "Inter" "JetBrainsMono Nerd Font"; do
  if grep -q . < <(fc-list ":family=$font" family 2>/dev/null); then
    printf '  [OK]       %s\n' "police $font"
  else
    printf '  [MANQUANT] %s\n' "police $font"
    missing_required=$((missing_required + 1))
  fi
done

echo ""
echo "-- Dépendances optionnelles --"

for dep in "${OPTIONAL_DEPS[@]}"; do
  if command -v "$dep" >/dev/null 2>&1; then
    printf '  [OK]       %s\n' "$dep"
  else
    printf '  [OPTIONNEL] %s\n' "$dep"
    missing_optional=$((missing_optional + 1))
  fi
done

# hdg-bluetooth installé mais inactif : BlueZ garde le contrôleur et aucun agent ne répond aux appairages.
if command -v hdg-bluetooth >/dev/null 2>&1; then
  for entry in "system hdg-bluetooth.service sudo systemctl" "user hdg-bluetooth-agent.service systemctl --user"; do
    read -r scope unit enable_cmd <<<"$entry"
    if systemctl "--$scope" is-enabled --quiet "$unit" 2>/dev/null; then
      printf '  [OK]       %s\n' "$unit"
    else
      printf '  [OPTIONNEL] %s\n' "$unit ($enable_cmd enable --now $unit)"
      missing_optional=$((missing_optional + 1))
    fi
  done
fi

echo ""
echo "=== Synthèse ==="
echo "Obligatoires manquantes : $missing_required"
echo "Optionnelles manquantes : $missing_optional"

if [ "$missing_required" -gt 0 ]; then
  echo "Erreur : des dépendances obligatoires sont manquantes !" >&2
  exit 1
else
  echo "Toutes les dépendances obligatoires sont présentes."
  exit 0
fi
