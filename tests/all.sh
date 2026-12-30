#!/bin/bash
# Runs every test, each in a desktop of its own, ten at a time, and reports each as it ends.
# Those that measure time or CPU come last, one by one, as the others would spoil their numbers.
# all.sh [name...] runs only those
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
out=$(mktemp -d)
tests=("$@")
[ $# -gt 0 ] || tests=("stress 1 looks" "stress 1 data" "stress 1 windows" "quick edit" "quick basics" "quick rough" share "settings pages 1" "settings pages 2" "settings use" polish motion look "menus apps" "menus tray" "menus keys" "switcher use" "switcher many" search
    "chaos search" "chaos tray" "chaos rest" "chaos pins" "tasks sort" "tasks list" "tasks end" "tasks rest" "tasks cost" "lab eq" "lab tone" "lab presets" "lab boost" "lab most" "lab pitch" "lab distort" "lab beside" "lab moods 1" "lab moods 2" "lab phones" "lab apps" "lab follow" "lab each" "lab each2" "lab viz" "lab slider" "lab voice" "lab own" "lab share" "lab page" "lab bands" "lab steady" "clips history" "clips popup" "clips limits" "clips paste" "clips lend" "clips slow" "clips together" "clips apps" "clips still" "clips x11" "clips rights" "emoji use" "emoji tones" "emoji settings" "emoji memory" extras players mouse levels "leave screen" "leave leaving" "leave helper" "leave stuck" "leave rough" "walls sites" "walls strip" "calendar days" "calendar notes" "calendar open" "cook snap" "cook quiet" "cook timer" "cook updates" docs drag "edges top" "edges left" "edges right" "edges bottom")
one() {
    read -r name part <<< "$1"
    monitors=1; [ "$name" = stress ] && monitors=2
    [ "$name" = polish ] && export SHOTS="${SHOTS:-$2}"       # It looks at one of its pictures
    [ "$1" = "clips x11" ] && export SLOSH_X=1
    [ "$1" = "clips rights" ] && export SLOSH_CHECKS=A=1
    ( flock 9; sleep 0.7 ) 9> "$2/gate"      # Desktops starting all at once would slow each other down
    from=$SECONDS log="$2/$1.txt"
    if ./nested.sh $monitors "python3 $PWD/$name.py $part > '$log' 2>&1"; then
        echo "== $1: $(grep -c '^ok' "$log") ok, $((SECONDS - from)) s"
    else
        touch "$2/failed"
        echo "== $1: $(grep -c '^ok' "$log") ok, $((SECONDS - from)) s, FAILED
$(grep -A12 -E '^FAIL|^Traceback' "$log" | cut -c1-400)"
    fi
}
export -f one
alone='^(tasks cost|clips still|lab steady|leave rough)$'
list() { printf '%s\n' "${tests[@]}" | grep -E "$@" "$alone" | tr '\n' '\0'; }
list -v | xargs -0 -r -P 10 -I{} bash -c 'one "$1" "$2"' _ {} "$out"
list | xargs -0 -r -P 1 -I{} bash -c 'one "$1" "$2"' _ {} "$out"
[ ! -e "$out/failed" ]; code=$?
rm -rf "$out"
exit $code
