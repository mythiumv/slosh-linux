import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services

// Lets tests/stress.py move the blob and look inside the running bar.
Scope {
    id: root
    required property var bars
    readonly property var bar: bars.instances[0] ?? null
    IpcHandler {
        target: "probe"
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
        function notices(): string { return JSON.stringify(Notices.shown.map(n => n.summary)); }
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
