#!/bin/bash
# Installs Slosh for this user. No root needed.
#   ./install.sh                 install or update
#   ./install.sh --replace-panel also remove Plasma's own panel (a backup is kept)
#   ./install.sh --uninstall     remove it again; your settings are kept
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
share=${XDG_DATA_HOME:-$HOME/.local/share}
target=$config/quickshell/slosh
backup=$config/slosh/plasma-layout-backup

plasma() { busctl --user --json=short call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$1"; }
stop() { qs -c slosh kill >/dev/null 2>&1 || true; }

# How many panels Plasma has, or nothing when Plasma does not answer
panels() { plasma 'print(panels().length)' | python3 -c 'import json, sys; print(int(json.load(sys.stdin)["data"][0]))'; }

case ${1:-} in
--uninstall)
    stop
    if [ -f "$backup" ] && [ "$(panels)" = 0 ]; then
        plasma 'loadTemplate("org.kde.plasma.desktop.defaultPanel")' >/dev/null
        echo "Plasma's standard panel is back. Your old layout is saved in $backup."
    fi
    [ ! -f "$target/scripts/keys.py" ] || python3 -I "$target/scripts/keys.py" off >/dev/null || true
    [ ! -f "$target/scripts/switcher.py" ] || python3 -I "$target/scripts/switcher.py" off >/dev/null || true
    rm -rf "$target" "$share/kwin/tabbox/slosh" "$share/slosh/bin"
    rm -f "$config/autostart/slosh.desktop" "$share/applications/slosh.desktop" "$share/applications/slosh-paste.desktop" "$share/icons/hicolor/scalable/apps/slosh.svg"
    echo "Slosh is gone. Your settings are still in $config/slosh, and what you copied in $share/slosh/clipboard."
    exit ;;
''|--replace-panel) ;;
*) sed -n '2,5s/^# \?//p' "$0"; exit 1 ;;
esac

missing=()
command -v qs >/dev/null || missing+=(quickshell)
command -v python3 >/dev/null || missing+=(python)
for module in kde/taskmanager:plasma-workspace kde/kirigami:kirigami; do
    [ -d "/usr/lib/qt6/qml/org/${module%%:*}" ] || missing+=("${module##*:}")
done
if [ ${#missing[@]} -gt 0 ]; then
    echo "Slosh needs these first:  sudo pacman -S ${missing[*]}"
    exit 1
fi

stop
mkdir -p "$config/quickshell" "$config/autostart" "$share/applications" "$config/slosh"
new=$(mktemp -d "$config/quickshell/.slosh-new.XXXXXX")
for part in shell.qml core services ui bar panels settings tasks shaders scripts icons switcher paste tests; do cp -r "$here/$part" "$new/"; done
rm -rf "$target"
mv "$new" "$target"
chmod 755 "$target"

# Two small programs for the clipboard: one keeps the history, one can only press paste
bin=$share/slosh/bin
mkdir -p "$bin"
for name in clip paste; do
    if gcc -O2 -o "$bin/.new" "$here/paste/$name.c" -lwayland-client 2>/dev/null; then mv -f "$bin/.new" "$bin/slosh-$name"
    else rm -f "$bin/.new"; echo "The clipboard history and pasting need gcc:  sudo pacman -S gcc wayland, then run this again."; break; fi
done
# Only KWin before 6.8 asks for this before it lets a program press keys
cat > "$share/applications/slosh-paste.desktop" <<D
[Desktop Entry]
Type=Application
Name=Slosh paste
Exec=$bin/slosh-paste
NoDisplay=true
X-KDE-Wayland-Interfaces=org_kde_kwin_fake_input
D

# KWin looks for window switchers here
mkdir -p "$share/kwin/tabbox"
rm -rf "$share/kwin/tabbox/slosh"
cp -rL "$here/switcher" "$share/kwin/tabbox/slosh"

mkdir -p "$share/icons/hicolor/scalable/apps"
cp "$here/icons/slosh.svg" "$share/icons/hicolor/scalable/apps/slosh.svg"

cat > "$config/autostart/slosh.desktop" <<D
[Desktop Entry]
Type=Application
Name=Slosh
Exec=env MALLOC_CONF=background_thread:true,dirty_decay_ms:2000,muzzy_decay_ms:0,narenas:4 qs -c slosh
Icon=slosh
OnlyShowIn=KDE;
D
cat > "$share/applications/slosh.desktop" <<D
[Desktop Entry]
Type=Application
Name=Slosh Settings
Comment=Customize the Slosh bar
Exec=qs -c slosh ipc call slosh settings
Icon=slosh
StartupWMClass=slosh
Categories=Settings;
Actions=launcher;telemetry;

[Desktop Action launcher]
Name=Open the launcher
Exec=qs -c slosh ipc call slosh launcher

[Desktop Action telemetry]
Name=Open telemetry
Exec=qs -c slosh ipc call slosh telemetry
D

if [ "${1:-}" = --replace-panel ] && [ "$(panels)" != 0 ]; then
    # Never without a backup, and Slosh starts either way
    layout=$config/plasma-org.kde.plasma.desktop-appletsrc
    [ -f "$layout" ] || layout=$config/plasmashell-appletsrc
    if grep -q "^plugin=org.kde.panel" "$layout" && cp "$layout" "$backup" && plasma 'panels().forEach(p => p.remove())' >/dev/null; then
        rm -f "$config/slosh/plasma-panels.json"
        echo "Plasma's panel is removed. Its layout is saved in $backup."
        echo "Plasma keeps notifications to itself until it restarts. Log out and in, or run:"
        echo "  systemctl --user restart plasma-plasmashell.service"
    else
        echo "Plasma's panel could not be removed, so it was left alone."
    fi
fi

# So Plasma finds the new icon right away
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1 || true
[ -n "${SLOSH_NO_START:-}" ] || setsid -f qs -c slosh >/dev/null 2>&1
echo "Slosh is installed and starts with Plasma. Right-click Start for its settings."
