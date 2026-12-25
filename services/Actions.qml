pragma Singleton
import QtQuick
import Quickshell
import qs.core
import "../core/schema.js" as Schema

Singleton {
    function run(command) { Quickshell.execDetached(["sh", "-c", command]); }
    function kwin(shortcut) {
        Quickshell.execDetached(["busctl", "--user", "call", "org.kde.kglobalaccel", "/component/kwin",
            "org.kde.kglobalaccel.Component", "invokeShortcut", "s", shortcut]);
    }
    // { do: one of Schema.actionNames, command: text }
    function chosen(place, gesture) {
        const own = Config.v.actions[place + "." + gesture];
        return own && Schema.actionNames.includes(own.do) ? own
            : { do: Schema.actionPlaces[place]?.[gesture] ?? "nothing", command: "" };
    }
    function choose(place, gesture, name, command) {
        Config.set("actions", Object.assign({}, Config.v.actions, { [place + "." + gesture]: { do: name, command: command } }));
    }
    function fire(place, gesture, bar, along) {
        const a = chosen(place, gesture);
        switch (a.do) {
        case "launcher": Ui.toggle("launcher", bar, along); break;
        case "settings": Ui.openSettings(); break;
        case "telemetry": Ui.toggle("telemetry", bar, along); break;
        case "play or pause": if (Media.player?.canTogglePlaying) Media.player.togglePlaying(); break;
        case "next song": if (Media.player?.canGoNext) Media.player.next(); break;
        case "previous song": if (Media.player?.canGoPrevious) Media.player.previous(); break;
        case "open player": Media.open(); break;
        case "volume up": Audio.step(1); break;
        case "volume down": Audio.step(-1); break;
        case "mute": Audio.mute(); break;
        case "next desktop": Desktops.go(Desktops.current + 1); break;
        case "previous desktop": Desktops.go(Desktops.current - 1); break;
        case "overview": kwin("Overview"); break;
        case "show desktop": kwin("Show Desktop"); break;
        case "krunner": Quickshell.execDetached(["krunner"]); break;
        case "search": Ui.toggle("search", bar, along); break;
        case "lock screen": Quickshell.execDetached(["loginctl", "lock-session"]); break;
        case "task manager": run(Config.v.monitorApp); break;
        case "sound settings": Quickshell.execDetached(["systemsettings", "kcm_pulseaudio"]); break;
        case "command": if (a.command) run(a.command); break;
        }
    }
}
