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

Installe les catalogues de paquets situés dans install/packages/, puis hdg-audio depuis sa
dernière version GitHub.
Variables d'environnement prises en compte :
  INSTALL_OPTIONAL_DESKTOP=1   Ajoute optional-desktop.txt et hdg-tools.txt
  INSTALL_OPTIONAL_APPS=1      Ajoute optional-apps.txt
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

# hdg-audio : hors des dépôts Arch, mais obligatoire (touches de volume). Paquet publié sur GitHub,
# installé seulement si sa somme de contrôle est bonne.
install_hdg_audio() {
  local base_url="https://github.com/hdg-zero/hdg-audio/releases/latest/download"
  local pkg_file="hdg-audio-x86_64.pkg.tar.zst"

  if command -v pacman >/dev/null 2>&1 && pacman -Q hdg-audio >/dev/null 2>&1; then
    log_ok "hdg-audio est déjà installé."
    return 0
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    log_dry "curl $base_url/{$pkg_file,SHA256SUMS} -> sha256sum --check"
    run_sudo pacman -U --needed --noconfirm "$pkg_file"
    return 0
  fi

  log_info "Téléchargement de hdg-audio..."
  local download_dir status=0
  download_dir="$(mktemp -d)" || return 1
  if ! curl -fsSL --retry 3 --output-dir "$download_dir" --remote-name-all \
    "$base_url/$pkg_file" "$base_url/SHA256SUMS"; then
    log_warn "Échec du téléchargement de hdg-audio."
    status=1
  # Seule la ligne du paquet compte : son absence de SHA256SUMS est aussi un échec.
  elif ! (cd "$download_dir" && grep -E "^[0-9a-f]{64} [ *]${pkg_file//./\\.}\$" SHA256SUMS | sha256sum --check --status); then
    log_warn "Somme de contrôle de hdg-audio incorrecte : paquet non installé."
    status=1
  elif ! run_sudo pacman -U --needed --noconfirm "$download_dir/$pkg_file"; then
    status=1
  fi
  rm -rf "$download_dir"
  return "$status"
}

# Un échec n'interrompt pas l'installation du reste du bureau : la vérification finale le signale.
if install_hdg_audio; then
  log_ok "hdg-audio traité."
else
  log_warn "hdg-audio n'a pas pu être installé, les touches de volume resteront sans effet : voir https://github.com/hdg-zero/hdg-audio"
fi

# Outils hdg : paquets construits par makepkg, qui installe lui-même les dépendances (dont Rust).
if [ "$INSTALL_OPTIONAL_DESKTOP" -eq 1 ]; then
  while read -r tool pkgbuild_dir; do
    if command -v pacman >/dev/null 2>&1 && pacman -Q "$tool" >/dev/null 2>&1; then
      log_ok "$tool est déjà installé."
      continue
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      log_dry "git clone https://github.com/hdg-zero/${tool}.git -> cd $pkgbuild_dir -> makepkg -si --nocheck --noconfirm"
      continue
    fi
    log_info "Construction de $tool depuis les sources..."
    build_dir="$(mktemp -d)"
    # Un échec de construction n'interrompt pas l'installation du reste du bureau.
    if git clone "https://github.com/hdg-zero/${tool}.git" "$build_dir/$tool" \
      && (cd "$build_dir/$tool/$pkgbuild_dir" && makepkg -si --nocheck --noconfirm </dev/null); then
      log_ok "$tool installé."
    else
      log_warn "$tool n'a pas pu être installé : voir https://github.com/hdg-zero/$tool"
    fi
    rm -rf "$build_dir"
  done < <(read_pkg_list "$PKG_DIR/hdg-tools.txt")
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
