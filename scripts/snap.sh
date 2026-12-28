#!/bin/sh
# snap.sh on|off <Slosh's settings folder> [settings as JSON]: has KWin run snap.js, and turns
# Plasma's own edge snapping, which shows a preview, off meanwhile. Off puts it back the way it was.
was=$2/plasma-snap-before
file=${XDG_RUNTIME_DIR:?}/slosh-snap.js
bus() { busctl --user --timeout=5 call org.kde.KWin "$@"; }
script() { bus /Scripting org.kde.kwin.Scripting "$@"; }
get() { kreadconfig6 --file kwinrc --group Windows --key "$1"; }
put() { k=$1; shift; kwriteconfig6 --file kwinrc --group Windows --key "$k" "$@"; }
back() { if [ -n "$2" ]; then put "$1" --type bool "$2"; else put "$1" --delete; fi; }
script unloadScript s slosh-snap >/dev/null 2>&1
case $1 in
on)
    { printf 'const C = %s;\n' "$3"; cat "$(dirname "$0")/snap.js"; } > "$file" || exit 1
    id=$(script loadScript ss "$file" slosh-snap | cut -d' ' -f2)
    case $id in ''|*[!0-9]*) echo "KWin did not take it"; exit 1 ;; esac
    bus "/Scripting/Script$id" org.kde.kwin.Script run >/dev/null || exit 1
    [ -e "$was" ] || printf '%s\n%s\n' "$(get ElectricBorderTiling)" "$(get ElectricBorderMaximize)" > "$was"
    put ElectricBorderTiling --type bool false; put ElectricBorderMaximize --type bool false ;;
off)
    rm -f "$file"
    [ -e "$was" ] || exit 0
    back ElectricBorderTiling "$(sed -n 1p "$was")"; back ElectricBorderMaximize "$(sed -n 2p "$was")"
    rm -f "$was" ;;
esac
bus /KWin org.kde.KWin reconfigure >/dev/null
