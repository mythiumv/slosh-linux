import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services

// Lets tests/stress.py move the blob and look inside the running bar.
Scope {
    id: root
    required property var bars
    property var quick: null
    property var menu: null
    property var parts: ({})
    property var settings: null         // The settings window's loader
    readonly property var bar: bars.instances[0] ?? null
    // Samples what is drawn on every frame, to see motion instead of only its end
    property var frames: []
    property real since: 0
    function sample() {
        const b = root.bar, pills = [];
        for (const c of b.strip.children) if (c.trail && c.side === "start") pills.push([c.a.x, c.b.x]);
        const x = t => { const p = t.mapToItem(b.strip, 0, 0); return b.upright ? p.y : p.x; };
        const f = b.targets.find(t => t.place === "search")?.children[1];
        const menu = root.settings?.item?.marker;
        return { t: Date.now() - since, pills: pills, search: f ? x(f) + f.children[0].width : 0,
            apps: b.targets.filter(t => t.drags && t.width > 0).map(x).sort((a, b) => a - b), blob: [b.bl.x, b.br.x], drawn: [b.lastBlob?.x, b.lastBlob?.z],
            menu: menu ? [menu.y, menu.height] : null };
    }
    IdleMonitor { id: idle; timeout: 1; respectInhibitors: true }
    FrameAnimation { id: recorder; onTriggered: root.frames.push(root.sample()) }
    IpcHandler {
        target: "probe"
        function record(): void { root.frames = []; root.since = Date.now(); recorder.running = true; }
        function recorded(): string { recorder.running = false; return JSON.stringify(root.frames); }
        function media(): string { const p = Media.player; return JSON.stringify(p ? { name: p.identity, playing: Media.playing, title: Media.title, on: Media.on } : null); }
        function buttons(): string { return JSON.stringify(root.bar.targets.filter(t => t.width === 32 && t.custom && t.modelData).map(t => [t.modelData[1], t.middle()])); }
        function window(): string { const w = root.settings?.item; return JSON.stringify(w ? { w: w.width, h: w.height, big: w.maximized, small: w.minimized } : null); }
        // Middle and size of everything in quick settings, on the screen
        function tiles(): string {
            const q = root.quick, o = q.body.mapToItem(null, 0, 0), out = {};
            for (const id in q.plan.spots) { const s = q.plan.spots[id]; out[id] = [o.x + s.x + s.w / 2, o.y + s.y + s.h / 2, s.w, s.h, Quick.items[id].on ?? false, Quick.items[id].value ?? 0]; }
            return JSON.stringify({ spots: out, order: q.order, saved: Quick.shown, spare: Quick.spare, editing: q.editing, x: o.x, y: o.y, w: q.room, tall: q.tall, ran: Quick.ran, awake: Quick.awake, night: Quick.night });
        }
        function menu(): string { const m = root.menu; return JSON.stringify(m.rows.map(r => [r.entry ? r.entry.text : r.text ?? "", r.entry ? [r.entry.enabled, r.entry.checkState, r.entry.hasChildren] : null])); }
        function task(name: string): string { const t = root.bar.targets.find(t => t.drags && t.width > 0 && (t.model?.display ?? "").includes(name)); return JSON.stringify(t ? { at: t.middle(), windows: t.windows, small: t.small, tucked: t.tucked, active: t.active, pids: t.pids(), others: t.others() } : null); }
        function desktops(): string { return JSON.stringify([Desktops.current, Desktops.count]); }
        // Each new part has a look() of its own, returning what its test needs, and may have act()
        function part(name: string): string { const p = name === "bands" ? Bands : name === "wallpapers" ? Walls : name === "snap" ? Snap : name === "timer" ? Countdown : name === "updates" ? Updates : root.parts[name]; return JSON.stringify((p?.item ?? p)?.look() ?? null); }
        function act(name: string, what: string, value: string): string { const p = root.parts[name] ?? ({ lab: Lab, clips: Clips, paste: Paste, procs: Procs, bands: Bands, wallpapers: Walls, updates: Updates })[name]; return JSON.stringify((p?.item ?? p).act(what, value) ?? null); }
        function idle(): string { return JSON.stringify(idle.isIdle); }
        function page(): string { return Ui.page; }
        function blob(): string { return JSON.stringify([root.bar.blobFrom, root.bar.blobTo]); }
        function places(): string { return JSON.stringify(root.bar.targets.map(t => t.place)); }
        function hover(index: int): void { root.bar.hovered = root.bar.targets[index] ?? null; }
        function press(down: bool): void { root.bar.press(down); }
        function fire(place: string, gesture: string): void { Actions.fire(place, gesture, root.bar, 100); }
        function gesture(index: int, name: string): void { root.bar.targets[index]?.fire(name); }
        function find(tip: string): int { return root.bar.targets.findIndex(t => t.tip.includes(tip)); }
        function look(index: int): string { const t = root.bar.targets[index]; return JSON.stringify({ focused: t.focused, small: t.model?.IsMinimized, windows: t.windows, menu: Ui.menu.map(m => m.text ?? "") }); }
        function pick(text: string): void { const m = Ui.menu.find(m => m.text === text); Ui.sheet = ""; m.run(); }
        function type(text: string): void { Search.query = text; }
        function sum(text: string): string { return Search.sum(text) ?? "none"; }
        function results(): string { return JSON.stringify({ query: Search.query, index: Search.index, list: Search.results.map(r => [r.title, r.note]) }); }
        function where(tip: string): string { const t = root.bar.targets.find(t => t.visible && t.width > 0 && t.tip.toLowerCase().includes(tip.toLowerCase())); return JSON.stringify(t ? t.middle() : null); }
        function apps(): string { return JSON.stringify(root.bar.targets.filter(t => t.drags && t.width > 0).map(t => [t.app, t.middle(), t.shift, t.carried]).sort((a, b) => a[1] - b[1])); }
        function tray(): string { return JSON.stringify({ bar: Tray.onBar.map(i => i.id), behind: Tray.behind.map(i => i.id) }); }
        function full(): string { return JSON.stringify([Fullscreen.on, Notices.playing, Notices.missed]); }
        function notices(): string { return JSON.stringify(Notices.shown.map(n => n.summary)); }
        function code(): string { return Config.lookCode(); }
        function shared(text: string): string { return JSON.stringify(Config.readLook(text)); }
        function melt(text: string): void { const l = Config.readLook(text); Ui.meltInto(() => Config.wear(l)); }
        function button(text: string): string { const find = i => { if (i.text === text && i.clicked && i.visible) return i; for (const c of i.children) { const f = find(c); if (f) return f; } return null; }; const b = find(root.settings.item.contentItem); if (b?.usable) b.clicked(); return String(!!b?.usable); }
        function melted(): string { return String(Ui.melt); }
        function paste(text: string): void { const find = i => { if (i.hint === "Paste a look here") return i; for (const c of i.children) { const f = find(c); if (f) return f; } return null; }; find(root.settings.item.contentItem).input.text = text; }
        function raw(text: string): string { return JSON.stringify(Config.importText(text)); }
        function profile(verb: string, name: string): void { Config[verb + "Profile"](name); }
        function state(): string {
            const b = root.bar;
            if (!b) return "{}";
            const pills = [], out = [];
            for (const c of b.strip.children) if (c.trail) pills.push(c);
            for (const p of pills) out.push({ side: p.side, shown: p.shown, start: p.start, length: p.length, a: p.a.x, b: p.b.x });
            return JSON.stringify({ span: b.span, moving: b.moving, flying: b.flight !== null, bl: b.bl.x, br: b.br.x,
                aimed: b.aimed, targets: b.targets.length, pills: out, hidden: b.hidden, over: b.pointed, away: b.away.x,
                bars: root.bars.instances.length, sheet: Ui.sheet, problem: Config.problem, w: b.width, h: b.height });
        }
    }
}
