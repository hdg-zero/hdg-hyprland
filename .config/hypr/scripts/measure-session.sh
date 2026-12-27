#!/usr/bin/env bash
#
# Mesure le démarrage, la mémoire et la réactivité de la session, sans rien modifier et sans sudo.
# À lancer dans un terminal de la session Hyprland. Le rapport contient des noms de programmes et de
# services, mais ni titre de fenêtre, ni nom de machine, ni nom d'utilisateur.
# Mode d'emploi et lecture des résultats : docs/diagnostic-lags.md

set -euo pipefail
export LC_ALL=C.UTF-8

CPU_SECONDS=20
SHELL_PARTS=(quickshell Hyprland hyprpaper hypridle)

section() {
  printf '\n=== %s ===\n' "$1"
}

# Une mesure impossible ne doit pas empêcher les suivantes.
try() {
  "$@" 2>/dev/null || echo "indisponible : $1"
}

versions() {
  echo "Noyau $(uname -r), machine allumée depuis $(($(cut -d. -f1 /proc/uptime) / 60)) min"
  try pacman -Q hyprland quickshell uwsm hyprpaper mesa qt6-base
  if command -v hyprctl >/dev/null 2>&1; then
    # Résolution, échelle et fréquence seulement : la description de l'écran contient son numéro de série.
    hyprctl monitors 2>/dev/null | grep -E '^[[:space:]]+([0-9]+x[0-9]+@|scale:)' || echo "écrans indisponibles"
  fi
}

boot() {
  try systemd-analyze time
  echo "-- Services système les plus lents"
  { systemd-analyze blame --no-pager 2>/dev/null || true; } | head -12
  echo "-- Chaîne qui retarde l'écran de connexion"
  { systemd-analyze critical-chain --no-pager graphical.target 2>/dev/null || true; } | head -15
}

# Début et fin de démarrage de chaque unité, par rapport au lancement de Hyprland.
session_start() {
  local origin loaded
  origin="$(systemctl --user show --property=InactiveExitTimestampMonotonic --value 'wayland-wm@*.service' 2>/dev/null \
    | awk '/^[1-9][0-9]*$/ && !found { print; found = 1 }')"
  if [ -z "$origin" ]; then
    echo "indisponible : aucune unité wayland-wm@ active (session ouverte sans UWSM ?)"
    return 0
  fi
  systemctl --user show --property=Id,InactiveExitTimestampMonotonic,ActiveEnterTimestampMonotonic '*.service' 2>/dev/null \
    | awk -v origin="$origin" '
        BEGIN { RS = ""; FS = "\n" }
        {
          id = ""; from = 0; to = 0
          for (i = 1; i <= NF; i++) {
            split($i, kv, "=")
            if (kv[1] == "Id") id = substr($i, 4)
            if (kv[1] == "InactiveExitTimestampMonotonic") from = kv[2]
            if (kv[1] == "ActiveEnterTimestampMonotonic") to = kv[2]
          }
          start = (from - origin) / 1000
          if (from > 0 && start > -5000 && start < 60000)
            printf "%8d ms  prêt en %6d ms  %s\n", start, (to > from ? (to - from) / 1000 : 0), id
        }' \
    | sort -n
  loaded="$(journalctl --user -b --no-hostname -o short-monotonic -g 'Configuration Loaded' 2>/dev/null \
    | awk -F '[][ ]+' '/^\[ *[0-9.]+\]/ && !found { print $2; found = 1 }')"
  if [ -n "$loaded" ]; then
    awk -v at="$loaded" -v origin="$origin" 'BEGIN { printf "%8d ms  barre chargée par Quickshell\n", at * 1000 - origin / 1000 }'
  fi
}

# PSS : la mémoire partagée est répartie entre les processus, la somme a donc un sens (pas celle des RSS).
memory() {
  free -m
  echo "-- PSS par programme, processus de cet utilisateur (Mo, nombre de processus)"
  local rollup pid
  for rollup in /proc/[0-9]*/smaps_rollup; do
    pid="${rollup//[^0-9]/}"
    awk -v name="$(cat "/proc/$pid/comm" 2>/dev/null || true)" \
      '/^Pss:/ { pss = $2 } /^SwapPss:/ { swap = $2 } END { if (pss) printf "%d\t%d\t%s\n", pss, swap, name }' \
      "$rollup" 2>/dev/null || true
  done | awk -F '\t' '
      { pss[$3] += $1; swap[$3] += $2; n[$3]++; total += $1 }
      END {
        for (name in pss) if (pss[name] > 3072)
          printf "%7.1f  %-18s x%-3d%s\n", pss[name] / 1024, name, n[name], (swap[name] > 1024 ? sprintf("  + %.0f en swap", swap[name] / 1024) : "")
        printf "%7.1f  TOTAL\n", total / 1024
      }' | sort -rn
  echo "-- Services des autres comptes, RSS (Mo)"
  ps -eo rss=,user=,comm= | awk -v me="$(id -un)" '$2 != me && $1 > 8192 { printf "%7.1f  %s\n", $1 / 1024, $3 }' | sort -rn | head -20
}

# Mémoire graphique, que le PSS ne compte pas. Un client DRM peut avoir plusieurs descripteurs.
gpu_memory() {
  cat /proc/"$1"/fdinfo/* 2>/dev/null | awk '
      /^drm-client-id:/ { client = $2; known = client in seen; seen[client] = 1 }
      /^drm-resident-/ && !known { factor = ($3 == "MiB" ? 1024 : ($3 == "KiB" ? 1 : 1 / 1024)); sum += $2 * factor }
      END { if (sum) printf "%.0f Mo de mémoire graphique", sum / 1024; else printf "mémoire graphique non exposée par le pilote" }'
}

shell_detail() {
  local name pid
  for name in "${SHELL_PARTS[@]}"; do
    pid="$(pgrep -u "$(id -u)" -ox "$name" || true)"
    [ -n "$pid" ] || { echo "$name : absent"; continue; }
    awk -v name="$name" -v threads="$(find "/proc/$pid/task" -mindepth 1 -maxdepth 1 | wc -l)" -v gpu="$(gpu_memory "$pid")" '
        /^Rss:/ { rss = $2 } /^Pss:/ { pss = $2 } /^Private_Dirty:/ { dirty = $2 }
        END { printf "%-11s RSS %d Mo, PSS %d Mo, propre au processus %d Mo, %d fils, %s\n", name, rss / 1024, pss / 1024, dirty / 1024, threads, gpu }
      ' "/proc/$pid/smaps_rollup" 2>/dev/null || echo "$name : illisible"
  done
  pid="$(pgrep -u "$(id -u)" -ox quickshell || true)"
  [ -n "$pid" ] || return 0
  echo "-- Quickshell, PSS par zone (Mo)"
  awk '
      /^[0-9a-f]+-[0-9a-f]+ / { zone = ($6 == "" ? "[allocations]" : $6); sub(/.*\//, "", zone) }
      /^Pss:/ { pss[zone] += $2 }
      END { for (zone in pss) if (pss[zone] > 1024) printf "%7.1f  %s\n", pss[zone] / 1024, zone }
    ' "/proc/$pid/smaps" | sort -rn | head -15
}

cpu_ticks() {
  # Le nom entre parenthèses peut contenir des espaces : on lit après la dernière.
  sed 's/.*) //' "/proc/$1/stat" 2>/dev/null | awk '{ print $12 + $13 }'
}

cpu_idle() {
  local name pid hz before after
  local -A pids=() start=()
  hz="$(getconf CLK_TCK)"
  for name in "${SHELL_PARTS[@]}"; do
    pid="$(pgrep -u "$(id -u)" -ox "$name" || true)"
    [ -n "$pid" ] || continue
    pids[$name]="$pid"
    start[$name]="$(cpu_ticks "$pid")"
  done
  echo "Pendant $CPU_SECONDS s, ne toucher ni la souris ni le clavier..."
  sleep "$CPU_SECONDS"
  for name in "${!pids[@]}"; do
    before="${start[$name]}"
    after="$(cpu_ticks "${pids[$name]}")"
    awk -v name="$name" -v ticks="$((after - before))" -v hz="$hz" -v seconds="$CPU_SECONDS" \
      'BEGIN { printf "%-11s %.2f %%\n", name, 100 * ticks / hz / seconds }'
  done
}

# Temps ajouté par UWSM à chaque lancement d'application, avec un programme qui ne fait rien.
launch_time() {
  local daemon=wayland-wm-app-daemon.service launcher begin was_active=0
  systemctl --user is-active --quiet "$daemon" 2>/dev/null && was_active=1
  for launcher in "uwsm app" "uwsm-app"; do
    command -v "${launcher%% *}" >/dev/null 2>&1 || { echo "$launcher : absent"; continue; }
    # Premier appel hors mesure : uwsm-app démarre son démon.
    $launcher -- true >/dev/null 2>&1 || { echo "$launcher : échec"; continue; }
    printf '%-9s' "$launcher"
    for _ in 1 2 3 4 5; do
      begin="${EPOCHREALTIME/[.,]/}"
      $launcher -- true >/dev/null 2>&1 || true
      printf ' %5d ms' "$(((${EPOCHREALTIME/[.,]/} - begin) / 1000))"
    done
    printf '\n'
  done
  [ "$was_active" -eq 1 ] || systemctl --user stop "$daemon" >/dev/null 2>&1 || true
}

case "${1:-}" in
  "") ;;
  *)
    echo "Usage : $0   (rapport sur la sortie standard, environ 30 s)" >&2
    exit 2
    ;;
esac

section "Versions et écrans"; versions
section "Allumage"; boot
section "Ouverture de la session (0 = lancement de Hyprland)"; session_start
section "Mémoire"; memory
section "Shell et compositeur"; shell_detail
section "Processeur au repos (100 % = un cœur)"; cpu_idle
section "Temps de lancement d'une application"; launch_time
