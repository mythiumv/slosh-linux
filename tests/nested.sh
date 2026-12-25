#!/bin/bash
# nested.sh <monitors> <command...>: runs a command in a headless KWin of its own
# It has a bus that starts nothing by itself, so no KDE service is launched
# without a display, and a systemd unit that ends whatever the test leaves behind.
# SLOSH_X=1 adds X11, SLOSH_CHECKS=A=1 keeps KWin's permission checks on.
if [ -z "${SLOSH_NESTED:-}" ]; then
    unit=slosh-test-$$-$RANDOM
    if [ -S "${XDG_RUNTIME_DIR:-/nowhere}/systemd/private" ]; then
        # A low weight keeps the desktop you are using smooth
        SLOSH_NESTED=1 systemd-run --user --scope --quiet --collect --unit="$unit" -p CPUWeight=20 -p MemoryMax=6G -p TimeoutStopSec=3 "$0" "$@"
        result=$?
        systemctl --user stop "$unit.scope" 2>/dev/null
        exit $result
    fi
    export SLOSH_NESTED=1
fi
n=$1; shift
dir=$(mktemp -d /tmp/slosh-nested-XXXXXX); chmod 700 "$dir"
trap 'rm -rf "$dir"' EXIT
export INNER="$*"
# This copy's window switcher, not the installed one
mkdir -p "$dir/share/kwin/tabbox"
for f in "${XDG_DATA_HOME:-$HOME/.local/share}"/*; do case ${f##*/} in kwin|klipper|slosh) ;; *) ln -s "$f" "$dir/share/" ;; esac; done
mkdir "$dir/share/klipper"      # Never your own clipboard history, nor Slosh's
cp -rL "$(dirname "${BASH_SOURCE[0]}")/../switcher" "$dir/share/kwin/tabbox/slosh"
cat > "$dir/bus.conf" <<B
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:dir=$dir</listen>
  <auth>EXTERNAL</auth>
  <policy context="default"><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/><allow own="*"/></policy>
</busconfig>
B
cat > "$dir/in.sh" <<'I'
[ -n "${SLOSH_X:-}" ] || unset DISPLAY
eval "$INNER"
echo $? > "$XDG_RUNTIME_DIR/result"
I
# A core limit of one byte is how the kernel is told to skip crash dumps
env -u DISPLAY -u WAYLAND_DISPLAY XDG_RUNTIME_DIR="$dir" XDG_CONFIG_HOME="$dir/config" XDG_DATA_HOME="$dir/share" TMPDIR="$dir" ${SLOSH_CHECKS:-KWIN_WAYLAND_NO_PERMISSION_CHECKS=1} QT_QPA_PLATFORM= QT_FORCE_STDERR_LOGGING=1 \
  prlimit --core=1:1 timeout 280 dbus-run-session --config-file="$dir/bus.conf" -- kwin_wayland --virtual --no-lockscreen --width 1920 --height 1080 --output-count "$n" \
  --socket slosh-test ${SLOSH_X:+--xwayland} --exit-with-session "bash $dir/in.sh" 2> "$dir/kwin.log"
result=$(cat "$dir/result" 2>/dev/null || { tail -5 "$dir/kwin.log" >&2; echo 1; })
exit "$result"
