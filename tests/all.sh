#!/bin/bash
# Runs every test, each in a desktop of its own, a few at a time. all.sh [name...] runs only those
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
out=$(mktemp -d); failed=0
tests=("${@:-}")
[ -n "${1:-}" ] || tests=("stress 1 looks" "stress 1 data" "stress 1 windows" polish motion players search extras mouse drag "chaos search" "chaos tray" "chaos rest" "chaos pins")
one() {
    read -r name part <<< "$1"
    monitors=1; [ "$name" = stress ] && monitors=2
    [ "$name" = polish ] && export SHOTS="${SHOTS:-$2}"       # It looks at one of its pictures
    ./nested.sh $monitors "python3 $PWD/$name.py $part > '$2/$1.txt' 2>&1"
    echo "$?" > "$2/$1.code"
}
export -f one
printf '%s\0' "${tests[@]}" | xargs -0 -P 8 -I{} bash -c 'one "$1" "$2"' _ {} "$out"
for t in "${tests[@]}"; do
    code=$(cat "$out/$t.code"); [ "$code" = 0 ] || failed=1
    echo "== $t: $(grep -c '^ok' "$out/$t.txt") ok$([ "$code" = 0 ] || echo ", FAILED")"
    grep -A12 -E '^FAIL|^Traceback' "$out/$t.txt" | cut -c1-400
done
rm -rf "$out"
exit $failed
