#!/usr/bin/env bash
# Contrôle statique du shell Quickshell (réglages : .qmllint.ini). Lancé par la CI sur Arch Linux.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."

QMLLINT="${QMLLINT:-/usr/lib/qt6/bin/qmllint}"
QML_DIR="${QML_DIR:-/usr/lib/qt6/qml}"

# Quickshell.Hyprland ne contient que des réexports, ce que qmllint prend pour un import raté.
# Une copie de son qmldir avec un type factice suffit à le résoudre.
overlay="$(mktemp -d)"
trap 'rm -rf "$overlay"' EXIT
mkdir -p "$overlay/Quickshell/Hyprland"
grep -E '^(module|import) ' "$QML_DIR/Quickshell/Hyprland/qmldir" >"$overlay/Quickshell/Hyprland/qmldir"
echo 'LintStub 1.0 LintStub.qml' >>"$overlay/Quickshell/Hyprland/qmldir"
printf 'import QtQml\nQtObject {}\n' >"$overlay/Quickshell/Hyprland/LintStub.qml"

# Le module des raccourcis hérite d'un type de Quickshell sans déclarer cette dépendance.
cp -R "$QML_DIR/Quickshell/Hyprland/_GlobalShortcuts" "$overlay/Quickshell/Hyprland/"
echo 'depends Quickshell' >>"$overlay/Quickshell/Hyprland/_GlobalShortcuts/qmldir"

# --bare : la copie corrigée passe avant les modules du système. Chemins absolus : avec un chemin relatif, qmllint ne relie pas les singletons à leur qmldir.
find "$PWD/.config/quickshell" -name '*.qml' -print0 |
    xargs -0 "$QMLLINT" --bare -I "$overlay" -I "$QML_DIR"
