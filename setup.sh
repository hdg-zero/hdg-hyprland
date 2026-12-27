#!/usr/bin/env bash
#
# Installateur modulaire et interactif de hdg-hyprland pour Arch Linux (post-install).

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=install/lib.sh
source "$REPO_DIR/install/lib.sh"

MODE="interactive"
ONLY_STEP=""
OPT_DESKTOP_OVERRIDE=""
OPT_APPS_OVERRIDE=""
OPT_AGENT_WS_OVERRIDE=""
DM_OVERRIDE=""
KEYMAP_OVERRIDE=""

usage() {
  cat <<'EOF'
Usage: ./setup.sh [options]

Installe et configure hdg-hyprland sur Arch Linux (post-installation avec réseau et sudo).
Sans option de profil (--minimal, --yes, --only), lance un assistant interactif posant
toutes les questions au démarrage avant d'exécuter les étapes.

Modes :
  (défaut)                  Assistant interactif
  -m, --minimal             Installation minimale non interactive (socle + yay + services + dotfiles, DM inchangé)
  -y, --yes                 Installation standard non interactive (socle + bureau optionnel + greetd/tuigreet)
      --only <étape>        Exécute une seule étape : yay | packages | services | dm | dotfiles

Options :
  -n, --dry-run             Simule les opérations sans modifier le système ni $HOME
      --dm <choix>          Display manager : greetd | ly | sddm | none
      --with-optional-desktop  Inclut les outils bureau optionnels (starship, btop, outils hdg, etc.)
      --no-optional-desktop    Exclut les outils bureau optionnels
      --with-optional-apps     Inclut les applications optionnelles (bitwarden, mullvad-vpn, etc.)
      --no-optional-apps       Exclut les applications optionnelles
      --with-agent-ws          Inclut agent-ws (compte Linux et conteneur séparés pour les agents IA)
      --no-agent-ws            Exclut agent-ws (défaut de tous les modes)
      --keymap <keymap>     Clavier console TTY pour greetd/ly (ex. fr-latin9)
      --skip-aur            Ignore yay et les paquets AUR
  -h, --help                Affiche cette aide
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -n|--dry-run)
      DRY_RUN=1
      shift
      ;;
    -m|--minimal)
      MODE="minimal"
      shift
      ;;
    -y|--yes)
      MODE="yes"
      shift
      ;;
    --only)
      if [ "$#" -lt 2 ]; then
        log_err "L'option --only attend une étape : yay, packages, services, dm ou dotfiles."
        exit 2
      fi
      MODE="only"
      ONLY_STEP="$2"
      shift 2
      ;;
    --dm)
      if [ "$#" -lt 2 ]; then
        log_err "L'option --dm attend une valeur : greetd, ly, sddm ou none."
        exit 2
      fi
      DM_OVERRIDE="$2"
      shift 2
      ;;
    --with-optional-desktop)
      OPT_DESKTOP_OVERRIDE=1
      shift
      ;;
    --no-optional-desktop)
      OPT_DESKTOP_OVERRIDE=0
      shift
      ;;
    --with-optional-apps)
      OPT_APPS_OVERRIDE=1
      shift
      ;;
    --no-optional-apps)
      OPT_APPS_OVERRIDE=0
      shift
      ;;
    --with-agent-ws)
      OPT_AGENT_WS_OVERRIDE=1
      shift
      ;;
    --no-agent-ws)
      OPT_AGENT_WS_OVERRIDE=0
      shift
      ;;
    --keymap)
      if [ "$#" -lt 2 ]; then
        log_err "L'option --keymap attend une valeur (ex. fr-latin9)."
        exit 2
      fi
      KEYMAP_OVERRIDE="$2"
      shift 2
      ;;
    --skip-aur)
      SKIP_AUR=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      log_err "Option inconnue : $1"
      usage >&2
      exit 2
      ;;
  esac
done

validate_dm() {
  case "$1" in
    greetd|ly|sddm|none) ;;
    *)
      log_err "Display manager invalide : '$1' (attendu : greetd, ly, sddm ou none)."
      exit 2
      ;;
  esac
}

prompt_dm_choice() {
  printf '\nChoix du gestionnaire de connexion (Display Manager) :\n'
  printf '  1) greetd + tuigreet (recommandé, TUI sobre pré-configuré UWSM)\n'
  printf '  2) ly                (TUI ultra-minimaliste sur tty2)\n'
  printf '  3) sddm              (graphique Qt/QML)\n'
  printf '  4) Ne rien modifier  (conserver le display manager actuel)\n'

  local choice
  while true; do
    read -r -p "Votre choix [1-4] (défaut : 1) : " choice
    choice="${choice:-1}"
    case "$choice" in
      1) DM_CHOICE="greetd"; return 0 ;;
      2) DM_CHOICE="ly"; return 0 ;;
      3) DM_CHOICE="sddm"; return 0 ;;
      4) DM_CHOICE="none"; return 0 ;;
      *) printf 'Choix invalide : saisissez un chiffre entre 1 et 4.\n' ;;
    esac
  done
}

dm_label() {
  case "$1" in
    greetd) printf 'greetd + tuigreet (UWSM)' ;;
    ly) printf 'ly (tty2)' ;;
    sddm) printf 'sddm' ;;
    none) printf 'Ne rien modifier' ;;
    *) printf '%s' "$1" ;;
  esac
}

bool_label() {
  if [ "$1" -eq 1 ]; then
    printf 'oui'
  else
    printf 'non'
  fi
}

run_wizard() {
  log_section "Installation hdg-hyprland (Arch Linux)"
  if [ "$DRY_RUN" -eq 1 ]; then
    log_info "(Mode simulation --dry-run : aucune modification effectuée)"
  fi
  printf '\nInclus systématiquement :\n'
  printf '  • Socle minimal (Hyprland, UWSM, Quickshell, PipeWire, hdg-audio, UPower, NetworkManager, BlueZ, polices, bat/eza/fd/ripgrep)\n'
  printf '  • Dépôt pacman signé [hdg] et sa clé, pour les applications hdg\n'
  printf '  • Assistant AUR yay (sauf --skip-aur)\n'
  printf '  • Services systemd essentiels et déploiement des dotfiles par liens symboliques\n\n'

  if [ -n "$OPT_DESKTOP_OVERRIDE" ]; then
    INSTALL_OPTIONAL_DESKTOP="$OPT_DESKTOP_OVERRIDE"
  elif ask_yes_no "Installer les outils bureau optionnels (starship, btop, outils hdg, hyprsunset, earlyoom) ?" "y"; then
    INSTALL_OPTIONAL_DESKTOP=1
  else
    INSTALL_OPTIONAL_DESKTOP=0
  fi

  if [ -n "$OPT_APPS_OVERRIDE" ]; then
    INSTALL_OPTIONAL_APPS="$OPT_APPS_OVERRIDE"
  elif ask_yes_no "Installer les applications optionnelles (bitwarden, mullvad-vpn, imagemagick, ghostscript) ?" "n"; then
    INSTALL_OPTIONAL_APPS=1
  else
    INSTALL_OPTIONAL_APPS=0
  fi

  if [ -n "$OPT_AGENT_WS_OVERRIDE" ]; then
    INSTALL_AGENT_WS="$OPT_AGENT_WS_OVERRIDE"
  elif ask_yes_no "Installer agent-ws (compte Linux et conteneur séparés pour les agents IA) ?" "n"; then
    INSTALL_AGENT_WS=1
  else
    INSTALL_AGENT_WS=0
  fi

  if [ -n "$DM_OVERRIDE" ]; then
    DM_CHOICE="$DM_OVERRIDE"
    validate_dm "$DM_CHOICE"
  else
    prompt_dm_choice
  fi

  if [ -n "$KEYMAP_OVERRIDE" ]; then
    CONSOLE_KEYMAP="$KEYMAP_OVERRIDE"
  elif { [ "$DM_CHOICE" = "greetd" ] || [ "$DM_CHOICE" = "ly" ]; } && ! { [ -f /etc/vconsole.conf ] && grep -q '^KEYMAP=' /etc/vconsole.conf; }; then
    if ask_yes_no "Aucun clavier console (KEYMAP) n'est défini. Configurer fr-latin9 (AZERTY) pour le TTY/greeter ?" "n"; then
      CONSOLE_KEYMAP="fr-latin9"
    fi
  fi

  printf '\n--- Récapitulatif ---\n'
  printf '  Mode simulation (--dry-run) : %s\n' "$(bool_label "$DRY_RUN")"
  printf '  Assistant AUR yay           : %s\n' "$([ "$SKIP_AUR" -eq 1 ] && printf 'ignoré' || printf 'oui')"
  printf '  Outils bureau optionnels    : %s\n' "$(bool_label "$INSTALL_OPTIONAL_DESKTOP")"
  printf '  Applications optionnelles   : %s\n' "$(bool_label "$INSTALL_OPTIONAL_APPS")"
  printf '  agent-ws (agents IA)        : %s\n' "$(bool_label "$INSTALL_AGENT_WS")"
  printf '  Display manager             : %s\n' "$(dm_label "$DM_CHOICE")"
  if [ -n "$CONSOLE_KEYMAP" ]; then
    printf '  Clavier console (KEYMAP)    : %s\n' "$CONSOLE_KEYMAP"
  fi
  printf '\n'

  if ! ask_yes_no "Lancer l'installation avec ces choix ?" "y"; then
    log_info "Installation annulée."
    exit 0
  fi
}

# Le paquet n'installe que les commandes : le compte et le conteneur demandent une étape interactive.
agent_ws_needs_setup() {
  [ "$INSTALL_AGENT_WS" -eq 1 ] && [ "$DRY_RUN" -eq 0 ] \
    && command -v agent-ws >/dev/null 2>&1 && [ ! -e /etc/agent-ia-env.conf ]
}

case "$MODE" in
  minimal)
    INSTALL_OPTIONAL_DESKTOP="${OPT_DESKTOP_OVERRIDE:-0}"
    INSTALL_OPTIONAL_APPS="${OPT_APPS_OVERRIDE:-0}"
    INSTALL_AGENT_WS="${OPT_AGENT_WS_OVERRIDE:-0}"
    DM_CHOICE="${DM_OVERRIDE:-none}"
    CONSOLE_KEYMAP="${KEYMAP_OVERRIDE:-}"
    validate_dm "$DM_CHOICE"
    ;;
  yes)
    INSTALL_OPTIONAL_DESKTOP="${OPT_DESKTOP_OVERRIDE:-1}"
    INSTALL_OPTIONAL_APPS="${OPT_APPS_OVERRIDE:-0}"
    INSTALL_AGENT_WS="${OPT_AGENT_WS_OVERRIDE:-0}"
    DM_CHOICE="${DM_OVERRIDE:-greetd}"
    CONSOLE_KEYMAP="${KEYMAP_OVERRIDE:-}"
    validate_dm "$DM_CHOICE"
    ;;
  only)
    INSTALL_OPTIONAL_DESKTOP="${OPT_DESKTOP_OVERRIDE:-0}"
    INSTALL_OPTIONAL_APPS="${OPT_APPS_OVERRIDE:-0}"
    INSTALL_AGENT_WS="${OPT_AGENT_WS_OVERRIDE:-0}"
    CONSOLE_KEYMAP="${KEYMAP_OVERRIDE:-}"
    if [ "$ONLY_STEP" = "dm" ]; then
      if [ -n "$DM_OVERRIDE" ]; then
        DM_CHOICE="$DM_OVERRIDE"
        validate_dm "$DM_CHOICE"
      elif [ -t 0 ]; then
        prompt_dm_choice
      else
        DM_CHOICE="greetd"
      fi
    else
      DM_CHOICE="${DM_OVERRIDE:-none}"
      validate_dm "$DM_CHOICE"
    fi
    ;;
  interactive)
    run_wizard
    ;;
esac

export DRY_RUN INSTALL_OPTIONAL_DESKTOP INSTALL_OPTIONAL_APPS INSTALL_AGENT_WS SKIP_AUR DM_CHOICE CONSOLE_KEYMAP

STEPS_DIR="$REPO_DIR/install/steps"

run_step() {
  local script="$1"
  shift
  "$STEPS_DIR/$script" "$@"
}

if [ "$MODE" = "only" ]; then
  case "$ONLY_STEP" in
    yay)      run_step "01-yay.sh" ;;
    packages) run_step "02-packages.sh" ;;
    services) run_step "03-services.sh" ;;
    dm)       run_step "04-display-manager.sh" ;;
    dotfiles) run_step "05-dotfiles.sh" ;;
    *)
      log_err "Étape inconnue : '$ONLY_STEP' (attendu : yay, packages, services, dm ou dotfiles)."
      exit 2
      ;;
  esac
  if agent_ws_needs_setup; then
    log_info "Prochaine étape pour agent-ws : lancez 'agent-ws setup', puis 'hyprctl reload' dans la session."
  fi
  exit 0
fi

run_step "01-yay.sh"
run_step "02-packages.sh"
run_step "03-services.sh"
run_step "04-display-manager.sh"
run_step "05-dotfiles.sh"

log_section "Vérification finale"
if [ "$DRY_RUN" -eq 1 ]; then
  log_dry "$REPO_DIR/.config/hypr/scripts/check-dependencies.sh"
  log_ok "Simulation terminée."
  exit 0
fi

if ! "$REPO_DIR/.config/hypr/scripts/check-dependencies.sh"; then
  log_warn "Certaines dépendances obligatoires manquent ou nécessitent un redémarrage / activation du service utilisateur."
fi

printf '\nProchaines étapes :\n'
if [ "$DM_CHOICE" != "none" ]; then
  printf '  1. Redémarrez le PC pour démarrer %s.\n' "$(dm_label "$DM_CHOICE")"
  printf '  2. Connectez-vous à la session Hyprland (uwsm-managed).\n'
else
  printf '  1. Lancez la session Hyprland (UWSM) depuis votre display manager ou TTY.\n'
fi
printf '  3. (Optionnel) Personnalisez vos écrans dans %s/.config/hypr/profiles/local.lua\n' "$REPO_DIR"
printf '     à partir du modèle %s/.config/hypr/profiles/local.lua.example.\n' "$REPO_DIR"
if agent_ws_needs_setup; then
  printf "  4. Lancez 'agent-ws setup' pour créer le compte et le conteneur de l'agent, puis 'hyprctl reload' dans la session.\n"
fi
