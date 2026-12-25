pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/lab.js" as L

// Headphone profiles from the AutoEQ project (MIT, by Jaakko Pasanen). Its list is
// fetched when you search and a profile when you pick it, and nothing is sent.
Singleton {
    id: root
    readonly property string dir: Config.dir + "/headphones"
    readonly property string site: (Quickshell.env("SLOSH_AUTOEQ") || "https://raw.githubusercontent.com/jaakkopasanen/AutoEq/master/results") + "/"
    readonly property string listPath: (Quickshell.env("SLOSH_CONFIG") || (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/slosh") + "/autoeq.md"
    property string problem: ""

    // The one in use
    readonly property string name: Config.v.headphones
    readonly property var profile: name ? L.profile(reader.words) : null
    property var kept: []           // Profiles on this computer
    FileView {
        id: reader
        property string words: ""
        path: root.name ? root.dir + "/" + L.fileName(root.name) + ".txt" : ""
        blockLoading: true
        printErrors: false
        onLoaded: words = text()
        onLoadFailed: words = ""
        onPathChanged: if (!path) words = ""
    }
    function use(name) { problem = ""; Config.set("headphones", name); }
    function forget(name) {
        if (root.name === name) use("");
        for (const o in Devices.profiles) if (Devices.profiles[o] === name) Devices.setProfile(o, "");
        kept = kept.filter(k => k !== name);
        Quickshell.execDetached(["rm", "-f", "--", dir + "/" + L.fileName(name) + ".txt"]);
    }
    function keep(name, text) {
        if (!L.profile(text)) { problem = "That is not a ParametricEQ or GraphicEQ file"; return false; }
        name = L.fileName(name);
        writer.path = dir + "/" + name + ".txt";
        writer.setText(text);
        if (!kept.includes(name)) kept = kept.concat([name]).sort();
        use(name);
        return true;
    }
    FileView { id: writer; preload: false; blockWrites: true; printErrors: false }

    // Search
    property string words: ""
    property string list: ""
    readonly property var found: words.trim().length > 1 ? L.headphones(list, words, 8) : []
    readonly property bool busy: lister.running || getter.running
    onWordsChanged: if (words.trim().length > 1 && !list && !lister.running) lister.running = true
    Process {
        id: lister
        // Kept for a month
        command: ["sh", "-c", 'mkdir -p "${2%/*}" && { [ -s "$2" ] && [ -z "$(find "$2" -mtime +30)" ] || { curl -fsSL --max-time 30 --max-filesize 8000000 -A slosh -o "$2.new" -- "$1" && mv -f "$2.new" "$2"; } || [ -s "$2" ]; } && cat "$2"', "sh", root.site + "INDEX.md", root.listPath]
        stdout: StdioCollector { onStreamFinished: { root.list = text; root.problem = text ? "" : "The AutoEQ list could not be loaded. Are you online?"; } }
    }
    function pick(entry) {
        if (!entry || getter.running) return;
        const name = L.fileName(entry.name + " (" + entry.by + ")");
        if (kept.includes(name)) { use(name); return; }
        getter.name = name;
        getter.command = ["curl", "-fsSL", "--max-time", "20", "--max-filesize", "100000", "-A", "slosh", "--", site + entry.path + "/" + encodeURIComponent(entry.name) + "%20ParametricEQ.txt"];
        getter.running = true;
    }
    Process {
        id: getter
        property string name
        stdout: StdioCollector { onStreamFinished: { if (text) root.keep(getter.name, text); else root.problem = "That profile could not be loaded"; } }
    }
    // A file of your own
    function take(path) {
        path = decodeURIComponent(String(path).replace(/^file:\/\//, ""));
        opener.name = path.slice(path.lastIndexOf("/") + 1).replace(/\.[^.]*$/, "");
        opener.command = ["head", "-c", "100000", "--", path];
        opener.running = true;
    }
    Process {
        id: opener
        property string name
        stdout: StdioCollector { onStreamFinished: root.keep(opener.name, text) }
    }
    Process {
        running: true
        command: ["sh", "-c", 'mkdir -p "$1" && cd "$1" && ls', "sh", root.dir]
        stdout: StdioCollector { onStreamFinished: root.kept = text.split("\n").filter(f => f.endsWith(".txt")).map(f => f.slice(0, -4)) }
    }

    // A profile for an output comes with it and goes with it. In between, what you pick by hand stays.
    readonly property string output: Audio.sink?.name ?? ""
    readonly property string linked: Devices.profiles[output] ?? ""
    onOutputChanged: if (output) moved.restart()
    Component.onCompleted: if (output) moved.restart()
    Timer {
        id: moved
        interval: 400       // A Bluetooth device appears in steps
        onTriggered: {
            if (!root.output || root.output === Devices.data.last) return;
            const away = !!Devices.data.away, before = Devices.data.before ?? "", now = root.name;
            Devices.put({ last: root.output, away: root.linked !== "", before: root.linked && !away ? now : before });
            if (root.linked) root.use(root.linked);
            else if (away) root.use(before);
        }
    }
    function link(on) {
        if (!output) return;
        Devices.setProfile(output, on ? name : "");
        Devices.put({ last: output, away: on, before: on && Devices.data.away ? Devices.data.before ?? "" : "" });
    }
    function look() { return { name: name, preamp: profile?.preamp, bands: profile?.bands.length ?? 0, kept: kept, found: found, busy: busy, problem: problem, linked: linked, output: output }; }
}
