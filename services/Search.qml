pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/schema.js" as Schema

// What the search bar finds: apps, sums, settings, files and the web.
Singleton {
    id: root
    property string query: ""
    property int index: 0
    property var files: []
    property var bars: []       // Monitors whose bar holds a search bar
    readonly property bool open: Ui.sheet === "search"
    readonly property string q: query.trim()

    onOpenChanged: { query = ""; index = 0; files = []; }
    onQChanged: { index = 0; files = []; if (q.length > 2 && Config.v.searchFiles) wait.restart(); else wait.stop(); }

    // Best matches first; also used by the launcher
    function apps(text) {
        const all = DesktopEntries.applications.values.filter(a => !a.noDisplay), t = text.trim().toLowerCase();
        if (!t) return all.sort((a, b) => a.name.localeCompare(b.name));
        const score = a => {
            const n = a.name.toLowerCase();
            if (n === t) return 5;
            if (n.startsWith(t)) return 4;
            if (n.split(/[\s\-_]+/).some(w => w.startsWith(t))) return 3;
            if (n.includes(t)) return 2;
            return (a.genericName + " " + a.keywords.join(" ") + " " + a.id).toLowerCase().includes(t) ? 1 : 0;
        };
        return all.map(a => [score(a), a]).filter(x => x[0]).sort((a, b) => b[0] - a[0] || a[1].name.localeCompare(b[1].name)).map(x => x[1]);
    }

    // + - * / % ^ and brackets. Returns null for anything that is not a sum.
    function sum(text) {
        const s = text.replace(/\s+/g, "").replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/");
        if (s.length > 200 || !/^[\d.+\-*\/%^()]+$/.test(s) || !/\d[)]*[+\-*\/%^]/.test(s)) return null;
        let i = 0, deep = 0, power, plus;
        const value = () => {
            if (s[i] === "-") { i++; return -power(); }
            if (s[i] === "+") { i++; return power(); }
            if (s[i] === "(") {
                if (++deep > 40) throw 0;
                i++;
                const v = plus();
                if (s[i++] !== ")") throw 0;
                return v;
            }
            const m = /^(\d+\.?\d*|\.\d+)/.exec(s.slice(i));
            if (!m) throw 0;
            i += m[0].length;
            return parseFloat(m[0]);
        };
        power = () => { const v = value(); if (s[i] === "^") { i++; return Math.pow(v, power()); } return v; };
        const times = () => { let v = power(); while ("*/%".includes(s[i] || " ")) { const o = s[i++], w = power(); v = o === "*" ? v * w : o === "/" ? v / w : v % w; } return v; };
        plus = () => { let v = times(); while (s[i] === "+" || s[i] === "-") { const o = s[i++], w = times(); v = o === "+" ? v + w : v - w; } return v; };
        try {
            const v = plus();
            return i === s.length && isFinite(v) ? String(parseFloat(v.toPrecision(12))) : null;
        } catch (e) { return null; }
    }

    readonly property var results: {
        if (!open || !q) return [];
        const out = [], low = q.toLowerCase(), total = sum(q);
        if (total !== null) out.push({ title: total, note: "Copy the answer", glyph: "accessories-calculator-symbolic", run: () => Quickshell.clipboardText = total });
        for (const a of apps(q).slice(0, 5)) out.push({ title: a.name, note: a.genericName || "App", icon: a.icon || "application-x-executable", run: () => Launch.open(a) });
        if (low.length > 2) for (const s of Schema.S.filter(s => (s.label + " " + s.group).toLowerCase().includes(low)).slice(0, 2))
            out.push({ title: s.label, note: "Slosh settings, " + Schema.path(s.section, s.group), glyph: "configure-symbolic", run: () => Ui.openSettings(s.section, s.key) });
        for (const f of files) out.push({ title: f.slice(f.lastIndexOf("/") + 1), note: f.slice(0, f.lastIndexOf("/")).replace(Quickshell.env("HOME"), "~") || "/", glyph: "document-open-symbolic",
            run: () => Launch.run(["xdg-open", f]) });
        if (Config.v.searchWeb.includes("%s")) out.push({ title: q, note: "Search the web", glyph: "internet-web-browser-symbolic",
            run: () => Launch.run(["xdg-open", Config.v.searchWeb.replace("%s", () => encodeURIComponent(q))]) });
        return out;
    }
    function move(by) { if (results.length) index = (index + by + results.length) % results.length; }
    function choose(i) {
        const r = results[i ?? index];
        if (!r) return;
        Ui.sheet = "";
        r.run();
    }

    Timer { id: wait; interval: 180; onTriggered: { finder.running = false; finder.asked = root.q; finder.running = true; } }
    Process {
        id: finder
        property string asked
        // Plasma's own file index; finds nothing when that is off
        command: ["timeout", "3", "baloosearch6", "-l", "4", "--", asked]
        stdout: StdioCollector { onStreamFinished: if (finder.asked === root.q && root.open) root.files = text.split("\n").filter(l => l.startsWith("/")).slice(0, 4) }
    }
}
