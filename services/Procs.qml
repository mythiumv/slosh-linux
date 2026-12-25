pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "procs.js" as Sorting

// What the task manager shows. Nothing is read while its window cannot be seen.
Singleton {
    id: root
    readonly property bool there: true
    readonly property bool pretend: Quickshell.env("SLOSH_TEST") === "1"
    property var ran: []            // What tests would have opened
    property bool watching: false   // The window can be seen
    property bool listing: false    // And shows its processes
    property var raise: () => false // Brings the window to the front, if it was not
    property var windows: () => []  // Asks the window for a list of { pid, id, name }
    property var now: null          // The last round, without its processes
    property var table: ({})        // Rows by key, see procs.js
    property var history: ({})
    property var info: ({})
    property var numbers: []
    property var sorted: ({ home: {}, entries: {} })
    property int rounds: 0
    readonly property bool gpus: now?.gpuEach ?? false
    readonly property int share: Config.v.tasksCpu === "whole PC" ? Math.max(now?.pc.logical ?? 1, 1) : 1
    onShareChanged: refill()
    onListingChanged: if (listing) resort()

    // Kept between visits
    property var kept: ({ page: "processes", folded: {}, width: 0, height: 0 })
    function keep(values) {
        const next = Object.assign({}, kept, values);
        if (JSON.stringify(next) === JSON.stringify(kept)) return;
        kept = next;
        saving.restart();
    }
    Timer { id: saving; interval: 500; onTriggered: file.setText(JSON.stringify(root.kept) + "\n") }
    FileView {
        id: file
        path: Config.dir + "/tasks.json"
        blockLoading: true
        printErrors: false
        onLoaded: { try { const k = JSON.parse(text()); if (k && typeof k === "object") root.kept = Object.assign({}, root.kept, k, { folded: Object.assign({}, k.folded) }); } catch (e) {} }
    }

    property var found: ({})        // Desktop entries that were looked up already
    function find(ids) {
        for (const id of ids) {
            if (!id) continue;
            if (!(id in found)) { const e = DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id); found[id] = e ? { id: e.id, name: e.id === "slosh" ? "Slosh" : e.name, icon: e.icon } : null; }
            if (found[id]) return found[id];
        }
        return null;
    }
    function add(h, name, value) { h[name] = (history[name] ?? []).concat([value ?? 0]).slice(-240); }
    function take(line) {
        let d;
        try { d = JSON.parse(line); } catch (e) { return; }
        const next = {};
        for (const p of d.procs) { const i = d.new[p[0]] ?? info[p[0]]; if (i) next[p[0]] = i; }
        info = next;
        numbers = d.procs;
        d.count = d.procs.length;
        d.gpuEach = d.procs.length > 0 && d.procs.some(p => p[4] !== null);
        delete d.procs; delete d.new;
        const h = {};
        add(h, "cpu", d.cpu.load);
        d.cpu.cores.forEach((c, i) => add(h, "core" + i, c));
        add(h, "memory", 100 * (d.mem.total - d.mem.free) / d.mem.total);
        for (const k of d.disks) { add(h, "disk:" + k.name, k.active); add(h, "diskread:" + k.name, k.read); add(h, "diskwrite:" + k.name, k.write); }
        for (const n of d.nets) { add(h, "net:" + n.name, n.down); add(h, "netup:" + n.name, n.up); }
        if (d.gpu) { add(h, "gpu", d.gpu.load); add(h, "vram", d.gpu.total ? 100 * d.gpu.used / d.gpu.total : 0); }
        history = h;
        now = d;
        if (listing) resort();
        rounds++;
    }
    function resort() { sorted = Sorting.sort(info, windows(), find); refill(); }
    function refill() { if (listing) table = Sorting.fill(sorted, info, numbers, share); }

    // Everything the performance pages can be about
    readonly property var parts: {
        const out = ["cpu", "memory"];
        for (const k of now?.disks ?? []) out.push("disk:" + k.name);
        for (const n of now?.nets ?? []) out.push("net:" + n.name);
        if (now?.gpu) out.push("gpu");
        return out.join("\n");
    }

    // Ending

    signal ended(string name, int count)
    property var mine: []           // All that tests may end, as they see your real processes
    // The whole app, or with `only` just this process
    function end(row, only) {
        if (!row || row.safe !== 0) return;
        // As they were when the row was shown, so a number that was given out again is left alone
        const pids = only || row.parent ? [row.token] : row.tokens;
        if (pretend && !pids.every(p => mine.includes(parseInt(p)))) { ran = ran.concat(["refused " + row.name]); return; }
        const inside = new Set(Object.values(info).filter(p => sorted.home[p.pid] === (row.parent ?? row.key)).map(p => p.pid));
        // Apps with windows of their own stay, even when this one started them
        const others = windows().map(w => w.pid).filter((p, i, l) => p > 1 && !inside.has(p) && l.indexOf(p) === i);
        const job = ending.createObject(root, { name: row.name });
        job.command = ["python3", "-I", Quickshell.shellPath("scripts/endtask.py")].concat(only || row.parent ? ["only"] : [], pids, ["not"], others.map(String));
        job.running = true;
    }
    Component {
        id: ending
        Process {
            id: job
            property string name
            property int count: 0
            stdout: StdioCollector { onStreamFinished: { try { job.count = JSON.parse(text).length; } catch (e) {} } }
            onExited: { root.ended(job.name, job.count); job.destroy(); }
        }
    }
    function showFile(path) {
        const args = ["busctl", "--user", "call", "org.freedesktop.FileManager1", "/org/freedesktop/FileManager1", "org.freedesktop.FileManager1", "ShowItems", "ass", "1", "file://" + encodeURI(path), ""];
        if (pretend) ran = ran.concat([path]); else Quickshell.execDetached(args);
    }

    // Started and stopped by hand: a new interval needs a new reader once the old one is gone
    Process {
        id: reader
        command: ["python3", "-I", Quickshell.shellPath("scripts/procs.py"), String(root.every)]
        stdout: SplitParser { onRead: line => { if (root.watching) root.take(line); } }
        onExited: if (root.watching) again.restart()
    }
    Timer { id: again; interval: 100; onTriggered: if (root.watching && !reader.running) reader.running = true }
    function apply() { if (reader.running) reader.running = false; else if (watching) again.restart(); }
    readonly property int every: Config.v.tasksEvery
    onEveryChanged: apply()
    onWatchingChanged: {
        apply();
        if (!watching) { history = {}; table = {}; info = {}; numbers = []; now = null; }
    }

    // For tests
    function act(what, value) {
        if (what === "sort") { const v = JSON.parse(value), s = Sorting.sort(v.info, v.windows, ids => null); return { home: s.home, kinds: Object.values(s.entries).reduce((o, e) => { o[e.key] = [e.kind, e.name, e.roots, e.safe]; return o; }, {}) }; }
        if (what === "mine") mine = value.split(",").map(Number);
        return { running: reader.running, pid: reader.processId ?? 0, rounds: rounds, ran: ran, now: now, history: Object.keys(history).length };
    }
}
