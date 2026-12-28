pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Super and what goes with it. KDE watches the keyboard and tells Slosh.
Singleton {
    id: root
    signal app(int number)
    property var busy: []           // Shortcuts another app has
    readonly property bool on: Config.v.superKeys
    readonly property string wanted: on ? "on " + [Config.v.superAlone !== "nothing" && "super", Config.v.superApps && "apps", Config.v.superDesktops && "desktops", Config.v.superSearch && "search", Config.v.superClips && "clipboard", Config.v.superEmoji && "emoji", Config.v.superWalls && "wallpapers", Config.v.superCalendar && "calendar", Config.v.keyTasks && "tasks", "-"].filter(v => v).join(",") : "off"
    property string done: ""
    onWantedChanged: wait.restart()
    Component.onCompleted: wait.restart()
    Timer {
        id: wait
        interval: 300
        onTriggered: {
            if (helper.running) { restart(); return; }
            if (root.wanted === root.done) return;
            const first = root.done === "";
            root.done = root.wanted;
            // Nothing to give back when they were never taken
            if (first && root.wanted === "off") { helper.command = ["sh", "-c", 'test ! -e "$1/keys-before.json" || exec python3 -I "$2" off', "sh", Config.dir, Quickshell.shellPath("scripts/keys.py")]; helper.running = true; return; }
            helper.command = ["python3", "-I", Quickshell.shellPath("scripts/keys.py")].concat(root.wanted.split(" "));
            helper.running = true;
        }
    }
    Process {
        id: helper
        stdout: StdioCollector { onStreamFinished: { try { root.busy = JSON.parse(text); } catch (e) { root.busy = []; } } }
    }
    function pressed(name) {
        const n = parseInt(name.slice(-1));
        if (name === "super") { if (["search", "launcher"].includes(Config.v.superAlone)) Ui.toggle(Config.v.superAlone, null, 0); else if (Config.v.superAlone === "quick settings") Ui.toggle("quick", null, 0); }
        else if (name === "search") Ui.toggle("search", null, 0);
        else if (["clipboard", "emoji", "wallpapers", "calendar"].includes(name)) Ui.toggle(name, null, 0);
        else if (name === "tasks") Actions.taskManager();
        else if (name.startsWith("app")) { Ui.sheet = ""; app(n); }
        else if (name.startsWith("desktop")) { Ui.sheet = ""; Desktops.go(n - 1); }
    }
    // Waits for KDE's signal, without asking again and again
    Process {
        id: ear
        running: root.on
        command: ["gdbus", "monitor", "--session", "--dest", "org.kde.kglobalaccel", "--object-path", "/component/slosh"]
        stdout: SplitParser {
            onRead: line => {
                const m = /globalShortcutPressed \('slosh', '(\w+)'/.exec(line);
                if (m) root.pressed(m[1]);
            }
        }
        onExited: if (root.on) again.restart()
    }
    Timer { id: again; interval: 3000; onTriggered: ear.running = root.on }
}
