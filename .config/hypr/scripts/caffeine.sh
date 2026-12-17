#!/usr/bin/env bash
#
# Script de contrôle du mode Caféine (anti-sommeil / maintien de l'écran allumé)
# Utilisable en CLI, par raccourci Hyprland ou par Quickshell.

set -euo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/caffeine-$(id -u)}"
STATE_FILE="$RUNTIME_DIR/caffeine.state"
PID_FILE="$RUNTIME_DIR/caffeine.pid"

qs_call() {
  local method="$1"
  if command -v quickshell >/dev/null 2>&1; then
    quickshell ipc call caffeine "$method"
  elif command -v qs >/dev/null 2>&1; then
    qs ipc call caffeine "$method"
  else
    return 1
  fi
}

stop_inhibitor() {
  if [ -f "$PID_FILE" ]; then
    local pid
    pid="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
    fi
    rm -f "$PID_FILE"
  fi
}

get_status() {
  if pidof quickshell >/dev/null 2>&1; then
    local qs_status
    if qs_status="$(qs_call "status" 2>/dev/null)"; then
      [ "$qs_status" = "enabled" ]
      return $?
    fi
  fi

  if [ -f "$STATE_FILE" ] && [ "$(cat "$STATE_FILE" 2>/dev/null || true)" = "enabled" ]; then
    if [ -f "$PID_FILE" ]; then
      local pid
      pid="$(cat "$PID_FILE" 2>/dev/null || true)"
      [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null
      return $?
    fi
    return 0
  fi
  return 1
}

enable_caffeine() {
  if pidof quickshell >/dev/null 2>&1 && qs_call "enable"; then
    return 0
  fi

  (umask 077 && mkdir -p "$RUNTIME_DIR")
  stop_inhibitor
  if command -v systemd-inhibit >/dev/null 2>&1; then
    systemd-inhibit --what=idle --who="Caffeine" --why="Mode Caféine" --mode=block sleep infinity >/dev/null 2>&1 &
    printf '%s' "$!" > "$PID_FILE"
  fi
  printf '%s' "enabled" > "$STATE_FILE"

  if command -v brightnessctl >/dev/null 2>&1; then
    brightnessctl -r >/dev/null 2>&1 || true
  fi

  if command -v hyprctl >/dev/null 2>&1; then
    hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })' >/dev/null 2>&1 || true
  fi

  if command -v notify-send >/dev/null 2>&1; then
    notify-send -a "Caffeine" -u normal "☕ Mode Caféine activé" "L'écran ne se mettra plus en veille." >/dev/null 2>&1 || true
  fi
}

disable_caffeine() {
  if pidof quickshell >/dev/null 2>&1 && qs_call "disable"; then
    return 0
  fi

  (umask 077 && mkdir -p "$RUNTIME_DIR")
  stop_inhibitor
  printf '%s' "disabled" > "$STATE_FILE"

  if command -v notify-send >/dev/null 2>&1; then
    notify-send -a "Caffeine" -u normal "☕ Mode Caféine désactivé" "Gestion normale de l'inactivité rétablie." >/dev/null 2>&1 || true
  fi
}

toggle_caffeine() {
  if pidof quickshell >/dev/null 2>&1 && qs_call "toggle"; then
    return 0
  fi

  if get_status; then
    disable_caffeine
  else
    enable_caffeine
  fi
}

ACTION="${1:-toggle}"

case "$ACTION" in
  toggle)
    toggle_caffeine
    ;;
  enable|on)
    enable_caffeine
    ;;
  disable|off)
    disable_caffeine
    ;;
  status)
    if get_status; then
      echo "enabled"
      exit 0
    else
      echo "disabled"
      exit 1
    fi
    ;;
  *)
    echo "Usage: $0 [toggle|enable|disable|status]" >&2
    exit 2
    ;;
esac
