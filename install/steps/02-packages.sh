#!/usr/bin/env bash
#
# Étape 02 : Installation des paquets officiels (pacman) et AUR (yay) selon les choix.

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
Usage: 02-packages.sh [-n|--dry-run] [-h|--help]

Installe les catalogues de paquets situés dans install/packages/. Ajoute à pacman le dépôt
signé [hdg], d'où viennent hdg-audio, hdg-tools.txt et, sur demande, agent-ws.
Variables d'environnement prises en compte :
  INSTALL_OPTIONAL_DESKTOP=1   Ajoute optional-desktop.txt et hdg-tools.txt
  INSTALL_OPTIONAL_APPS=1      Ajoute optional-apps.txt
  INSTALL_AGENT_WS=1           Ajoute agent-ws
  SKIP_AUR=1                   Ignore aur.txt
EOF
      exit 0
      ;;
    *)
      log_err "Option inconnue : $1"
      exit 2
      ;;
  esac
done

log_section "Étape 2/5 — Installation des paquets"

require_arch_linux
require_non_root
require_sudo

PKG_DIR="$REPO_DIR/install/packages"
mapfile -t core_pkgs < <(read_pkg_list "$PKG_DIR/official-core.txt")
raw_official=("${core_pkgs[@]}")

if [ "$INSTALL_OPTIONAL_DESKTOP" -eq 1 ]; then
  mapfile -t desktop_pkgs < <(read_pkg_list "$PKG_DIR/optional-desktop.txt")
  raw_official+=("${desktop_pkgs[@]}")
  log_info "Outils bureau optionnels inclus (${#desktop_pkgs[@]} paquets)."
else
  log_skip "Outils bureau optionnels non sélectionnés."
fi

if [ "$INSTALL_OPTIONAL_APPS" -eq 1 ]; then
  mapfile -t app_pkgs < <(read_pkg_list "$PKG_DIR/optional-apps.txt")
  raw_official+=("${app_pkgs[@]}")
  log_info "Applications optionnelles incluses (${#app_pkgs[@]} paquets)."
else
  log_skip "Applications optionnelles non sélectionnées."
fi

# Déduplication tout en conservant l'ordre de déclaration.
official_pkgs=()
declare -A seen_pkgs=()
for pkg in "${raw_official[@]}"; do
  if [ -n "$pkg" ] && [ -z "${seen_pkgs[$pkg]:-}" ]; then
    seen_pkgs["$pkg"]=1
    official_pkgs+=("$pkg")
  fi
done

if [ "${#official_pkgs[@]}" -gt 0 ]; then
  log_info "Installation de ${#official_pkgs[@]} paquets officiels via pacman..."
  run_sudo pacman -S --needed --noconfirm "${official_pkgs[@]}"
  log_ok "Paquets officiels traités."
fi

# Applications hdg, depuis leur dépôt pacman. hdg-audio est obligatoire (touches de volume) ;
# agent-ws n'est installé que sur demande explicite.
hdg_pkgs=(hdg-audio)
if [ "$INSTALL_OPTIONAL_DESKTOP" -eq 1 ]; then
  mapfile -t -O "${#hdg_pkgs[@]}" hdg_pkgs < <(read_pkg_list "$PKG_DIR/hdg-tools.txt")
fi
if [ "$INSTALL_AGENT_WS" -eq 1 ]; then
  if [ -e /usr/local/bin/agent-ws ]; then
    log_ok "agent-ws est déjà installé depuis un clone (/usr/local)."
  else
    hdg_pkgs+=(agent-ws)
  fi
fi

# Un échec n'interrompt pas l'installation du reste du bureau : la vérification finale le signale.
if add_hdg_repo "$REPO_DIR/install/hdg.asc" && run_sudo pacman -S --needed --noconfirm "${hdg_pkgs[@]}"; then
  log_ok "Applications hdg traitées : ${hdg_pkgs[*]}."
else
  log_warn "Applications hdg non installées (${hdg_pkgs[*]}). Sans hdg-audio, les touches de volume restent sans effet. Pour réessayer : sudo pacman -Syu, puis ./setup.sh --only packages"
fi

if [ "$SKIP_AUR" -eq 1 ]; then
  log_skip "Paquets AUR ignorés (--skip-aur)."
  exit 0
fi

mapfile -t aur_pkgs < <(read_pkg_list "$PKG_DIR/aur.txt")
if [ "${#aur_pkgs[@]}" -eq 0 ]; then
  log_ok "Aucun paquet AUR supplémentaire à installer."
  exit 0
fi

if [ "$DRY_RUN" -ne 1 ] && ! command -v yay >/dev/null 2>&1; then
  log_err "yay est requis pour installer les paquets AUR : ${aur_pkgs[*]}"
  exit 1
fi

log_info "Installation de ${#aur_pkgs[@]} paquets AUR via yay..."
run_cmd yay -S --needed --noconfirm "${aur_pkgs[@]}"
log_ok "Paquets AUR traités."
