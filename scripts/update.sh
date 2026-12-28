#!/bin/bash
# update.sh slosh|system: opens a terminal and updates there, so you see what happens and can stop it
self=$(readlink -f "$0")
if [ "${2:-}" != here ]; then
    for t in "${TERMINAL:-}" konsole kitty alacritty foot ghostty wezterm xterm; do
        [ -n "$t" ] && command -v "$t" >/dev/null || continue
        case ${t##*/} in kitty|foot) exec "$t" bash "$self" "$1" here ;; wezterm) exec "$t" start -- bash "$self" "$1" here ;; *) exec "$t" -e bash "$self" "$1" here ;; esac
    done
    notify-send -a Slosh -i slosh "No terminal found" "Run this in one: bash $self $1 here"
    exit 1
fi
finish() { echo; read -rp "Press Enter to close this window. "; exit "${1:-0}"; }
if [ "$1" = system ]; then
    if command -v arch-update >/dev/null; then arch-update; else sudo pacman -Syu; fi
    finish $?
fi
from=${SLOSH_SOURCE:-https://github.com/mythiumv/slosh-linux.git}
to=${XDG_DATA_HOME:-$HOME/.local/share}/slosh/source      # Only ever used for this
echo "Getting Slosh from $from"
if [ -d "$to/.git" ]; then git -C "$to" fetch -q "$from" main && git -C "$to" reset -q --hard FETCH_HEAD
else mkdir -p "$(dirname "$to")" && git clone -q "$from" "$to"; fi || { echo "That did not work. Nothing was changed."; finish 1; }
old=$(cat "$(dirname "$self")/../version" 2>/dev/null)
echo; echo "New:"; { [ -n "$old" ] && git -C "$to" log -20 --format='  %s' "$old..HEAD" 2>/dev/null; } || git -C "$to" log -5 --format='  %s'
echo; read -rp "Install it? [Y/n] " answer
[[ $answer != [nN]* ]] || { echo "Nothing was changed."; finish; }
bash "$to/install.sh"
finish $?
