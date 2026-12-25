pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Everything you copied. Plasma keeps this in the tray of its panel, so it went
// away with the panel. While Plasma's is running, that one is used instead.
Singleton {
    id: root
    readonly property string folder: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/slosh/clipboard"
    property bool plasma: false             // Plasma keeps the history
    property bool asked: false
    property var kept: []                   // { id, kind, text, size, w, h, pin, at }, newest first
    property var theirs: []
    property bool known: false              // The kept ones were read
    readonly property var entries: plasma ? theirs : kept
    readonly property bool there: plasma || (Paste.built && Config.v.clipsOn)
    readonly property string problem: plasma || Paste.built ? "" : "Needs gcc once: install it, then run install.sh again"
    property string last: ""                // What the watcher said last

    readonly property var sorted: entries.filter(e => e.pin).concat(entries.filter(e => !e.pin))
    function found(query) {
        const words = query.trim().toLowerCase().split(/\s+/).filter(w => w);
        if (!words.length) return sorted;
        return sorted.filter(e => { const t = (e.kind === "image" ? "picture image " + e.w + "x" + e.h : e.text).toLowerCase(); return words.every(w => t.includes(w)); });
    }

    function take(line) {
        let e;
        try { e = JSON.parse(line); } catch (x) { return; }
        const before = last;
        last = e.kind;
        // An app takes what it copied along when it closes, so it is put back. Not after
        // a secret, and not when nothing was copied since the last time.
        if (e.kind === "empty") { if (kept.length && (before === "" || before === "entry")) refill.restart(); else last = before; return; }
        if (e.kind === "kept") last = "entry";
        if (!e.id) return;
        last = "entry";
        const old = kept.find(k => k.id === e.id);
        change([Object.assign(e, { pin: old?.pin ?? false, at: Date.now() })].concat(kept.filter(k => k !== old)));
    }
    Timer { id: refill; interval: 80; onTriggered: { const e = root.kept.reduce((a, b) => !a || b.at > a.at ? b : a, null); if (e && root.last === "empty") Quickshell.execDetached(root.setter(e)); } }
    function setter(e) { return [Paste.bin + "/slosh-clip", "set", e.kind, folder + "/" + e.id]; }

    function change(list) {
        let left = Config.v.clipsMax;
        const next = list.filter(e => e.pin || left-- > 0), gone = kept.concat(list).filter(e => !next.some(n => n.id === e.id)).map(e => e.id);
        kept = next;
        if (gone.length) Quickshell.execDetached(["rm", "-f", "--"].concat(gone.filter((g, i) => gone.indexOf(g) === i).map(g => folder + "/" + g)));
        saving.restart();
    }
    readonly property int most: Config.v.clipsMax
    onMostChanged: if (known) change(kept)
    function pin(e) { if (!plasma) change(kept.map(k => k.id === e.id ? Object.assign({}, k, { pin: !k.pin }) : k)); }
    function remove(e) { if (!plasma) change(kept.filter(k => k.id !== e.id)); }
    function clear() { if (plasma) run(["clearClipboardHistory"]); else change(kept.filter(k => k.pin)); }

    // Copies it, and pastes it where you were
    function pick(e) {
        if (!e) return;
        Ui.sheet = "";
        if (!plasma && !Paste.built) { if (e.kind === "text") Quickshell.clipboardText = e.text; Paste.press(); return; }
        // The watcher does not look at our own, so it goes to the top here
        if (!plasma) { change([Object.assign({}, e, { at: Date.now() })].concat(kept.filter(k => k.id !== e.id))); Paste.kept(setter(e).slice(1)); return; }
        copying.command = klipper(["setClipboardContents", "s", e.text]);
        copying.running = true;
    }
    Process { id: copying; onExited: code => { if (!code) Paste.press(); } }

    // Plasma's own
    function klipper(args) { return ["busctl", "--user", "--json=short", "call", "org.kde.klipper", "/klipper", "org.kde.klipper.klipper"].concat(args); }
    function run(args) { Quickshell.execDetached(klipper(args)); look.restart(); }
    Timer { id: look; interval: 200; onTriggered: root.ask() }
    function ask() { if (!asking.running) asking.running = true; }
    Component.onCompleted: ask()
    Connections { target: Ui; function onSheetChanged() { if (Ui.sheet === "clipboard") root.ask(); } }
    Process {
        id: asking
        // Fails at once when Plasma does not have it, without starting anything
        command: ["busctl", "--user", "--json=short", "--auto-start=no", "call", "org.kde.klipper", "/klipper", "org.kde.klipper.klipper", "getClipboardHistoryMenu"]
        stdout: StdioCollector { id: answer }
        onExited: code => {
            root.plasma = code === 0;
            root.asked = true;
            if (code) return;
            try { root.theirs = JSON.parse(answer.text).data[0].filter(t => t).map((t, i) => ({ id: "p" + i, kind: "text", text: t, size: t.length, pin: false, at: 0 })); } catch (e) {}
        }
    }

    // Ours: one small program that sleeps until something is copied
    readonly property bool watching: asked && !plasma && Paste.built && Config.v.clipsOn && known
    readonly property string how: Config.v.clipsImages ? "1" : "0"
    onWatchingChanged: apply()
    onHowChanged: apply()
    property bool meant: false      // Stopped by us, so it need not wait before it starts again
    function apply() {
        if (watcher.running) { meant = true; watcher.running = false; }
        else if (watching) { again.wait = 60; again.restart(); }
    }
    Timer { id: again; property int wait: 60; interval: wait; onTriggered: if (root.watching) watcher.running = true }
    Process {
        id: watcher
        command: [Paste.bin + "/slosh-clip", "watch", root.folder, root.how]
        stdout: SplitParser { onRead: line => root.take(line) }
        onExited: { again.wait = root.meant ? 20 : 2000; root.meant = false; if (root.watching) again.restart(); }
    }

    Process {       // Only for you to read. What the list does not know is thrown away.
        id: tidy
        running: true
        command: ["sh", "-c", 'umask 077; mkdir -p "$1" && chmod 700 "$1" && cd "$1" && for f in *; do case $f in index.json|"*") ;; *) grep -qF "\\"${f%.part}\\"" index.json 2>/dev/null && [ "$f" = "${f%.part}" ] || rm -f -- "$f" ;; esac; done; cat index.json 2>/dev/null', "sh", root.folder]
        stdout: StdioCollector { onStreamFinished: root.read(text) }
    }
    FileView {
        id: index
        path: root.known ? root.folder + "/index.json" : ""
        printErrors: false
        preload: false
        atomicWrites: true
    }
    function read(text) {
        if (known) return;
        try { kept = JSON.parse(text).filter(e => /^[0-9a-f]{16}$/.test(e.id) && ["text", "image", "files"].includes(e.kind)); } catch (e) {}
        known = true;
    }
    Timer { id: saving; interval: 300; onTriggered: index.setText(JSON.stringify(root.kept) + "\n") }

    function act(what, value) {
        const e = kept.find(k => k.id === value || k.text === value);
        if (what === "pin" && e) pin(e);
        else if (what === "remove" && e) remove(e);
        else if (what === "clear") clear();
        return { there: there, plasma: plasma, last: last, watching: watcher.running, pid: watcher.processId, entries: entries };
    }
}
