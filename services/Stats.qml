pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root
    property var now: null
    property var history: ({ cpu: [], gpu: [], ram: [], vram: [], net: [], disk: [] })
    property real peakDown: 0
    property real peakUp: 0
    readonly property var graphs: ["cpu", "gpu", "ram", "vram", "net", "disk"]
    readonly property var cards: graphs.concat(["top cpu", "top ram"])

    function list(text) {
        const out = [];
        for (const n of text.toLowerCase().split(/[,;]/).map(s => s.trim()))
            if (cards.includes(n) && !out.includes(n)) out.push(n);
        return out;
    }
    function pinned(card) { return list(Config.v.statPins).includes(card); }
    function togglePin(card) {
        const pins = list(Config.v.statPins);
        Config.set("statPins", (pins.includes(card) ? pins.filter(p => p !== card) : pins.concat([card])).join(","));
    }

    function num(v, digits, unit) { return v === null || v === undefined ? "-" : v.toFixed(digits) + unit; }
    function rate(b) { return b >= 1e6 ? (b / 1e6).toFixed(1) + " mb/s" : Math.round(b / 1e3) + " kb/s"; }
    function of(a, b) { return num(a, 1, "") + "/" + num(b, 0, " gb"); }

    // 0 to 100, for bars and graphs
    function level(card) {
        const n = now;
        if (!n) return 0;
        switch (card) {
        case "cpu": return n.cpu.load;
        case "gpu": return n.gpu?.load ?? 0;
        case "ram": return 100 * n.ram.used / n.ram.total;
        case "vram": return n.gpu?.total ? 100 * n.gpu.used / n.gpu.total : 0;
        case "net": return peakDown > 0 ? 100 * n.net.down / peakDown : 0;
        case "disk": return n.disk.active;
        }
        return 0;
    }
    function hot(card) { return card !== "net" && level(card) > Config.v.statWarn; }
    function value(card) {
        if (!now) return "";
        if (card === "net") return rate(now.net.down);
        if (card === "disk") return Math.round(100 * now.disk.used / now.disk.total) + "%";
        if ((card === "gpu" || card === "vram") && !now.gpu) return "-";
        return Math.round(level(card)) + "%";
    }
    function detail(card) {
        const n = now;
        if (!n) return "";
        const temp = t => t === null || t === undefined ? "" : " " + Math.round(t) + "°";
        switch (card) {
        case "cpu": return num(n.cpu.clock, 2, " ghz") + temp(n.cpu.temp);
        case "gpu": return n.gpu ? num(n.gpu.clock, 2, " ghz") + temp(n.gpu.temp) : "";
        case "ram": return of(n.ram.used, n.ram.total);
        case "vram": return n.gpu ? of(n.gpu.used, n.gpu.total) : "";
        case "net": return "up " + rate(n.net.up);
        case "disk": return rate(n.disk.read + n.disk.write);
        }
        return "";
    }
    function uptime(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s / 3600) % 24, m = Math.floor(s / 60) % 60;
        return (d ? d + "d " : "") + (d || h ? h + "h " : "") + m + "m";
    }
    function rows(card) {
        const n = now;
        if (!n) return [];
        const g = n.gpu;
        switch (card) {
        case "cpu": return [["clock", num(n.cpu.clock, 2, " ghz")], ["fastest core", num(n.cpu.fastest, 2, " ghz")],
            ["temperature", num(n.cpu.temp, 0, "°")], ["processes", String(n.cpu.processes)], ["uptime", uptime(n.cpu.uptime)]];
        case "gpu": return g ? [["clock", num(g.clock, 2, " ghz")], ["temperature", num(g.temp, 0, "°")],
            ["power", num(g.power, 0, " w")], ["fan", num(g.fan, 0, "%")]] : [["no supported card", ""]];
        case "ram": return [["used", of(n.ram.used, n.ram.total)], ["swap", of(n.ram.swapUsed, n.ram.swapTotal)]];
        case "vram": return g ? [["used", of(g.used, g.total)], ["clock", num(g.memClock, 2, " ghz")]] : [];
        case "net": return [["upload", rate(n.net.up)], ["received", (n.net.received / 1e6).toFixed(0) + " mb"],
            ["peak down", rate(peakDown)], ["peak up", rate(peakUp)]];
        case "disk": return [["used", num(n.disk.used, 0, "") + "/" + num(n.disk.total, 0, " gb")], ["active", num(n.disk.active, 0, "%")],
            ["read", rate(n.disk.read)], ["write", rate(n.disk.write)], ["temperature", num(n.disk.temp, 0, "°")]];
        case "top cpu": return n.topCpu.map(t => [t[0], t[1].toFixed(1) + "%"]);
        case "top ram": return n.topRam.map(t => [t[0], t[1].toFixed(1) + " gb"]);
        }
        return [];
    }
    function take(line) {
        try { now = JSON.parse(line); } catch (e) { return; }
        peakDown = Math.max(peakDown, now.net.down);
        peakUp = Math.max(peakUp, now.net.up);
        const h = {};
        for (const c of graphs)
            h[c] = history[c].concat([c === "net" ? now.net.down : level(c)]).slice(-240);
        history = h;
    }

    readonly property int interval: Config.v.statInterval
    onIntervalChanged: { reader.running = false; again.restart(); }
    // Only the panel lists processes
    readonly property bool full: Ui.sheet === "telemetry"
    onFullChanged: if (reader.running) reader.write(full ? "all\n" : "some\n")
    Process {
        id: reader
        stdinEnabled: true
        onStarted: write(root.full ? "all\n" : "some\n")
        command: ["python3", "-I", Quickshell.shellPath("scripts/stats.py"), String(root.interval)]
        stdout: SplitParser { onRead: line => root.take(line) }
        onExited: again.restart()
    }
    Timer { id: again; interval: 600; running: true; onTriggered: reader.running = true }
}
