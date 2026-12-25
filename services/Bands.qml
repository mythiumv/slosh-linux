pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Frequency bands of what the output plays, from sound/bands.c. It only runs while
// a visualizer is on screen, and says nothing in silence.
Singleton {
    id: root
    readonly property int count: 24
    property int watchers: 0            // Visualizers on screen
    property bool on: false             // Something has been playing for a moment
    property var levels: []             // 0 to 1, low notes first
    property bool there: false          // The helper was built
    Process { running: true; command: ["test", "-x", Paste.bin + "/slosh-bands"]; onExited: code => root.there = code === 0 }
    readonly property bool wanted: there && watchers > 0 && node !== ""
    readonly property string node: Audio.sink?.name ?? ""
    property string at: ""              // The output it listens to
    onNodeChanged: settle.restart()
    Component.onCompleted: settle.restart()
    Timer { id: settle; interval: 300; onTriggered: root.at = root.node }
    Process {
        running: root.wanted && root.at === root.node
        command: [Paste.bin + "/slosh-bands", root.count, root.at]
        stdout: SplitParser { onRead: line => root.hear(line) }
        onRunningChanged: { root.levels = []; begin.stop(); if (root.on) end.restart(); }
    }
    function hear(line) {
        const next = [];
        let sound = false;
        for (let i = 0; i < line.length; i++) { const n = (line.charCodeAt(i) - 48) / 63; next.push(n); if (n > 0) sound = true; }
        levels = next;          // Also before it shows, as a steady sound is told only once
        if (!sound) { begin.stop(); end.restart(); }
        else { end.stop(); if (!on && !begin.running) begin.start(); }
    }
    // A short ding does not move the bar, nor does a pause between two songs
    Timer { id: begin; interval: 1500; onTriggered: root.on = true }
    Timer { id: end; interval: 4000; onTriggered: { root.on = false; root.levels = []; } }
    // Bar `i` of `bars`: the loudest of its bands, or between two when there are more bars than bands
    function level(i, bars) {
        const n = levels.length;
        if (!n) return 0;
        if (bars >= n) { const x = Math.min(i / Math.max(bars - 1, 1), 1) * (n - 1), k = Math.min(Math.floor(x), n - 2); return levels[k] + (levels[k + 1] - levels[k]) * (x - k); }
        let most = 0;
        for (let k = Math.floor(i * n / bars); k < Math.floor((i + 1) * n / bars); k++) most = Math.max(most, levels[k]);
        return most;
    }
    function look() { return { on: on, watchers: watchers, levels: levels, at: at }; }
}
