# shellcheck shell=bash
#
# ~/.bashrc
#

umask 0002

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

PS1='[\u@\h \W]\$ '

# BASH HISTORY
export HISTSIZE=50000
export HISTFILESIZE=100000

export HISTCONTROL=ignoredups:erasedups # ignore les doublons
shopt -s histappend			# ajoute au lieu d'ecraser
# Partage en temps réel sans relire tout le fichier. Pas d'export : un bash enfant sans .bashrc
# exécuterait les fonctions de Starship sans les connaître.
PROMPT_COMMAND="history -a; history -n${PROMPT_COMMAND:+; $PROMPT_COMMAND}"

# Starship
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash)"
fi

# ALIAS
alias lumi="brightnessctl s "

alias wifi-off="nmcli radio wifi off"
alias wifi-on="nmcli radio wifi on"
alias wifi-config="hdg-nm"

alias ls="eza --icons=always"
alias tree="eza -TL"

alias convert="magick"

alias compress-pdf="gs -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 -dPDFSETTINGS=/screen -dNOPAUSE -dQUIET -dBATCH -sOutputFile=output.pdf"

alias cat="bat --paging=never"

# Rappels plutôt qu'alias : des alias grep=rg ou find=fd casseraient les options GNU collées.
grep() {
  [ -t 2 ] && printf '\e[2m(rappel : rg fait la même chose en plus rapide)\e[0m\n' >&2
  command grep --color=auto "$@"
}

find() {
  [ -t 2 ] && printf '\e[2m(rappel : fd fait la même chose en plus simple)\e[0m\n' >&2
  command find "$@"
}

# Réinitialise un contrôleur Bluetooth figé. Le démon hdg-bluetooth le fait seul quand il détecte la
# panne ; l'alias sert à le forcer. Diagnostic : hdg-bluetooth doctor.
alias fix-bt='hdg-bluetooth reset'

export PATH="$PATH:$HOME/.local/bin"

# Bordure de l'agent IA (agent-ws, facultatif) sur ce terminal pendant la commande. Sous-shell : la
# marque est retirée même après une interruption.
if [ -n "${KITTY_PID:-}" ] && command -v agent-ia-enter >/dev/null 2>&1; then
  _agent_tag() {
    hyprctl dispatch "hl.dsp.window.tag({ tag = \"$1agent-ws\", window = \"pid:$KITTY_PID\" })" >/dev/null 2>&1
  }
  _agent_session() (
    trap '_agent_tag -' EXIT
    _agent_tag +
    command "$@"
  )
  agent-ia-enter() { _agent_session agent-ia-enter "$@"; }
  ai() { _agent_session ai "$@"; }
fi

alias ll="ls -lh"

# Réglages propres à la machine, hors du dépôt.
if [ -f "$HOME/.bashrc.local" ]; then
  # shellcheck source=/dev/null
  . "$HOME/.bashrc.local"
fi
