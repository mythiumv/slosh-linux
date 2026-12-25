#!/bin/bash
# nested.sh <monitors> <command...>: runs a command in a headless KWin of its own
n=$1; shift
dir=$(mktemp -d); chmod 700 "$dir"
export INNER="$*"
cat > "$dir/in.sh" <<'I'
unset DISPLAY
eval "$INNER"
echo $? > "$XDG_RUNTIME_DIR/result"
I
env -u DISPLAY -u WAYLAND_DISPLAY XDG_RUNTIME_DIR="$dir" XDG_CONFIG_HOME="$dir/config" KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 QT_QPA_PLATFORM= \
  timeout 280 dbus-run-session kwin_wayland --virtual --no-lockscreen --width 1920 --height 1080 --output-count "$n" \
  --socket slosh-test --exit-with-session "bash $dir/in.sh" 2> "$dir/kwin.log"
result=$(cat "$dir/result" 2>/dev/null || { tail -5 "$dir/kwin.log" >&2; echo 1; })
rm -rf "$dir"
exit "$result"
