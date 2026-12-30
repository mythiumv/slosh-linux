#!/bin/bash
# Installs Slosh for this user. Only missing packages need sudo.
#   ./install.sh                 install or update; asks about Plasma's own panel
#   ./install.sh --replace-panel remove that panel without asking (a backup is kept)
#   ./install.sh --uninstall     remove it again; your settings are kept
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
share=${XDG_DATA_HOME:-$HOME/.local/share}
target=$config/quickshell/slosh
backup=$config/slosh/plasma-layout-backup

plasma() { busctl --user --json=short call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$1"; }
stop() { qs -c slosh kill >/dev/null 2>&1 || true; }

reload_bus() { busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null 2>&1 || true; }

# How many panels Plasma has, or nothing when Plasma does not answer
panels() { plasma 'print(panels().length)' | python3 -c 'import json, sys; print(int(json.load(sys.stdin)["data"][0]))'; }

case ${1:-} in
--uninstall)
    # Only Plasma can take its shortcuts and panel back
    if [[ ${XDG_CURRENT_DESKTOP:-} != *KDE* ]] && [ -d "$target" ] && command -v plasmashell >/dev/null && [ -f "$config/slosh/keys-before.json" -o -f "$backup" ]; then
        echo "Slosh still has to give Plasma its shortcuts and panel back. Log in to Plasma and run this again."; exit 1
    fi
    stop
    if [ -f "$backup" ] && [ "$(panels)" = 0 ]; then
        plasma 'loadTemplate("org.kde.plasma.desktop.defaultPanel")' >/dev/null
        echo "Plasma's standard panel is back. Your old layout is saved in $backup."
    fi
    [ ! -f "$target/scripts/keys.py" ] || python3 -I "$target/scripts/keys.py" off >/dev/null || true
    [ ! -f "$target/scripts/switcher.py" ] || python3 -I "$target/scripts/switcher.py" off >/dev/null || true
    [ ! -f "$target/scripts/levels.sh" ] || sh "$target/scripts/levels.sh" off "$config/slosh" || true
    [ ! -f "$target/scripts/snap.sh" ] || sh "$target/scripts/snap.sh" off "$config/slosh" || true
    rm -rf "$target" "$share/kwin/tabbox/slosh" "$share/slosh/bin" "$share/slosh/source"
    rm -f "$config/autostart/slosh.desktop" "$share/applications/slosh.desktop" "$share/applications/slosh-update.desktop" "$share/applications/slosh-paste.desktop" "$share/icons/hicolor/scalable/apps/slosh.svg" "$share/dbus-1/services/org.kde.LogoutPrompt.service"
    reload_bus
    echo "Slosh is gone. Your settings are still in $config/slosh, and what you copied in $share/slosh/clipboard."
    exit ;;
''|--replace-panel) ;;
*) sed -n '2,5s/^# \?//p' "$0"; exit 1 ;;
esac

if [ "$EUID" = 0 ]; then echo "Run this as yourself, without sudo. It asks for your password if it needs it."; exit 1; fi
if ! command -v pacman >/dev/null; then echo "This installer is for CachyOS and other Arch systems."; exit 1; fi
if ! command -v plasmashell >/dev/null || [[ ${XDG_CURRENT_DESKTOP:-} != *KDE* || ${XDG_SESSION_TYPE:-} != wayland ]]; then
    echo "Slosh needs KDE Plasma on Wayland. Log in to a Plasma (Wayland) session and run this again."
    exit 1
fi

missing=$(pacman -T quickshell python kirigami plasma-workspace plasma-desktop pipewire pipewire-audio swh-plugins rubberband-ladspa libnotify gcc wayland || true)
if [ -n "$missing" ]; then
    echo "Slosh needs:" $missing
    # Arch does not support installing without updating: Quickshell has to match the installed Qt
    echo "pacman installs that together with your system updates, and asks first."
    sudo pacman -Syu --needed $missing
fi

stop
mkdir -p "$config/quickshell" "$config/autostart" "$share/applications" "$config/slosh"
new=$(mktemp -d "$config/quickshell/.slosh-new.XXXXXX")
for part in shell.qml core services ui bar panels settings tasks shaders scripts icons switcher paste sound tests; do cp -r "$here/$part" "$new/"; done
# Which version this is, for the update notice. One with changes of your own has none.
if [ -e "$here/.git" ] && [ -z "$(git -C "$here" status --porcelain 2>/dev/null || echo x)" ]; then git -C "$here" rev-parse HEAD > "$new/version"; fi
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
# And one that hears what is playing, for the visualizer
if gcc -O2 -I/usr/include/pipewire-0.3 -I/usr/include/spa-0.2 -D_REENTRANT -o "$bin/.new" "$here/sound/bands.c" -lpipewire-0.3 -lm 2>/dev/null; then mv -f "$bin/.new" "$bin/slosh-bands"
else rm -f "$bin/.new"; echo "The visualizer could not be built, so it stays away. Everything else works."; fi
# And one that Plasma asks for its logout screen. It opens Slosh's, or Plasma's own when Slosh does not answer.
if gcc -O2 -o "$bin/.new" "$here/paste/leave.c" -lsystemd 2>/dev/null; then
    mv -f "$bin/.new" "$bin/slosh-leave"
    mkdir -p "$share/dbus-1/services"
    printf '[D-BUS Service]\nName=org.kde.LogoutPrompt\nExec=%s\n' "$bin/slosh-leave" > "$share/dbus-1/services/org.kde.LogoutPrompt.service"
    reload_bus
else rm -f "$bin/.new"; echo "Ctrl+Alt+Del keeps Plasma's logout screen, as the helper for it could not be built."; fi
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
cat > "$share/applications/slosh-update.desktop" <<D
[Desktop Entry]
Type=Application
Name=Slosh Update
Comment=Check for updates now
Exec=qs -c slosh ipc call slosh updates
Icon=slosh
StartupNotify=false
Categories=Settings;
D

replace=${1:-}
if [ -z "$replace" ] && [ -t 0 ] && [ "$(panels 2>/dev/null || echo 0)" != 0 ]; then
    echo "Slosh can replace Plasma's own panel. Your layout is saved first; uninstalling brings back the standard panel."
    read -rp "Remove Plasma's panel? [y/N] " answer
    [[ $answer != [yY]* ]] || replace=--replace-panel
fi
if [ "$replace" = --replace-panel ] && [ "$(panels)" != 0 ]; then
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
[ -n "${SLOSH_NO_START:-}" ] || setsid -f qs -c slosh </dev/null >/dev/null 2>&1
echo "Slosh is installed and starts with Plasma. Right-click Start for its settings."
