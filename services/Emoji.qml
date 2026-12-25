pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The emoji themselves. They are only in memory while the popup is in use.
Singleton {
    id: root
    // [emoji, name, group, search text, [other skin tones]]
    property var list: []
    property string problem: ""
    readonly property bool there: list.length > 0
    readonly property bool wanted: Ui.sheet === "emoji"
    onWantedChanged: {
        if (!wanted) { leaving.restart(); return; }
        leaving.stop();
        if (!list.length && !reader.running) reader.running = true;
    }
    Timer { id: leaving; interval: Quickshell.env("SLOSH_TEST") === "1" ? 4000 : 60000; onTriggered: { root.list = []; root.byText = {}; root.gone(); } }
    signal gone()
    Process {
        id: reader
        command: ["python3", "-I", Quickshell.shellPath("scripts/emoji.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const all = JSON.parse(text), index = {};
                    for (const e of all) { index[e[0]] = e; for (const t of e[4]) index[t] = e; }
                    root.byText = index;
                    root.list = all;
                    root.problem = "";
                } catch (e) { root.problem = "Plasma's emoji dictionaries are missing (plasma-desktop)"; }
            }
        }
    }
    property var byText: ({})
    function entry(text) { return byText[text] ?? null; }

    // Remembered: the last ones, and the tone last picked for each
    property var recent: []
    property var tones: ({})
    readonly property var toneNames: ["light", "medium-light", "medium", "medium-dark", "dark"]
    // All its people in one tone
    function inTone(e, name) {
        const n = toneNames.indexOf(name), marks = ["\u{1F3FB}", "\u{1F3FC}", "\u{1F3FD}", "\u{1F3FE}", "\u{1F3FF}"];
        if (n < 0) return e[0];
        return e[4].find(t => t.includes(marks[n]) && marks.every((m, i) => i === n || !t.includes(m))) ?? e[0];
    }
    function shown(e) {
        if (!e[4].length) return e[0];
        const own = tones[e[0]];
        return own && (own === e[0] || e[4].includes(own)) ? own : inTone(e, Config.v.emojiTone);
    }
    readonly property string tone: Config.v.emojiTone
    property bool loaded: false
    onToneChanged: if (loaded && Object.keys(tones).length) { tones = {}; save(); }     // The new one is meant for all
    function setTone(e, text) {
        const next = Object.assign({}, tones);
        if (text === inTone(e, Config.v.emojiTone)) delete next[e[0]]; else next[e[0]] = text;
        tones = next;
        save();
    }
    function used(text) {
        recent = [text].concat(recent.filter(t => t !== text)).slice(0, 100);
        save();
    }
    function forget(text) { recent = recent.filter(t => t !== text); save(); }
    function save() { file.setText(JSON.stringify({ recent: recent, tones: tones }) + "\n"); }
    FileView {
        id: file
        path: Config.dir + "/emoji.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (Array.isArray(d.recent)) root.recent = d.recent.filter(t => typeof t === "string" && t.length < 40).slice(0, 100);
                if (d.tones && typeof d.tones === "object") root.tones = d.tones;
            } catch (e) {}
            root.loaded = true;
        }
        onLoadFailed: root.loaded = true
    }

    // Every word must be in it; those whose name begins with it come first
    function find(text) {
        const words = text.toLowerCase().split(/\s+/).filter(w => w);
        const good = [];
        for (let i = 0; i < list.length; i++) {
            const e = list[i], all = " " + e[3];
            if (e[0] === text || e[4].includes(text)) { good.push([-1, i]); continue; }
            let score = 0;
            for (const w of words) {
                const at = all.indexOf(" " + w);
                if (at < 0) { if (w.length > 2 && all.includes(w)) score += 40; else { score = -1; break; } }
                else score += e[1].toLowerCase().startsWith(w) ? 0 : at < e[1].length ? 4 : 12;
                if (at >= 0 && !(all + " ").includes(" " + w + " ")) score += 6;
            }
            if (score >= 0) good.push([score, i]);
        }
        return good.sort((a, b) => a[0] - b[0] || a[1] - b[1]).slice(0, 400).map(g => list[g[1]]);
    }
}
