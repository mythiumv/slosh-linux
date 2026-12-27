#!/bin/sh
# levels.sh on|off <Slosh's settings folder>: hides Plasma's own volume and brightness popup, or
# puts it back the way it was. Plasma notices at once.
was=$2/plasma-popup-before
put() { kwriteconfig6 --file plasmarc --group OSD --key Enabled --notify "$@"; }
case $1 in
on)
    [ -e "$was" ] || kreadconfig6 --file plasmarc --group OSD --key Enabled > "$was" || exit 1
    put --type bool false ;;
off)
    [ -e "$was" ] || exit 0
    v=$(cat "$was")
    if [ -n "$v" ]; then put "$v"; else put --delete; fi && rm -f "$was" ;;
esac
