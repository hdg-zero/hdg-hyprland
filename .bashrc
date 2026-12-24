# shellcheck shell=bash
#
# ~/.bashrc
#

umask 0002

# Désactivé : lancé d'ici, le portail GTK mourait avec le premier terminal fermé. Il est
# normalement activé à la demande par D-Bus/systemd (xdg-desktop-portal-gtk.service).
# if [ -n "${WAYLAND_DISPLAY:-}" ] && [ -x /usr/lib/xdg-desktop-portal-gtk ] && ! pgrep -u "$USER" -f "/usr/lib/xdg-desktop-portal-[g]tk" >/dev/null 2>&1; then
#   /usr/lib/xdg-desktop-portal-gtk -r >/dev/null 2>&1 &
# fi

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

PS1='[\u@\h \W]\$ '

# BASH HISTORY
export HISTSIZE=50000
export HISTFILESIZE=100000

export HISTCONTROL=ignoredups:erasedups # ignore les doublons
shopt -s histappend			# ajoute au lieu d'ecraser
export PROMPT_COMMAND="history -a; history -n${PROMPT_COMMAND:+; $PROMPT_COMMAND}" # partage temps reel sans relire tout le fichier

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

# Added by LM Studio CLI (lms) & Local user binaries
export PATH="$PATH:$HOME/.local/bin:$HOME/.lmstudio/bin"
# End of LM Studio CLI section

alias ll="ls -lh"
