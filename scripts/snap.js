// Runs inside KWin, with C (Slosh's snap settings) put in front by snap.sh. A window that is dropped
// at the edge of the screen snaps there. Nothing shows while it is dragged.
const snapped = new Map();      // window: { before, at }
function same(a, b) { return Math.abs(a.x - b.x) < 3 && Math.abs(a.y - b.y) < 3 && Math.abs(a.width - b.width) < 3 && Math.abs(a.height - b.height) < 3; }
function place(cursor, screen, area) {
    const s = screen.geometry, left = cursor.x - s.x < C.near, right = s.x + s.width - 1 - cursor.x < C.near, top = cursor.y - s.y < C.near, bottom = s.y + s.height - 1 - cursor.y < C.near;
    if (!left && !right) return !top || C.top === "nothing" ? null : C.top === "maximize" ? "maximize" : cut(area, 0, 1, 0, 0.5);
    // A corner reaches further along the side than the edge itself
    const deep = Math.max(C.near, s.height * 0.12), up = cursor.y - s.y < deep, down = s.y + s.height - 1 - cursor.y < deep;
    const x = left ? 0 : C.split, w = left ? C.split : 1 - C.split;
    return C.corners && up ? cut(area, x, w, 0, C.row) : C.corners && down ? cut(area, x, w, C.row, 1 - C.row) : cut(area, x, w, 0, 1);
}
function copy(g) { return { x: g.x, y: g.y, width: g.width, height: g.height }; }
// The gap is the same at the screen's edge and between two windows
function cut(a, x, w, y, h) {
    const g = C.gap, W = a.width - g, H = a.height - g;
    return { x: Math.round(a.x + g + W * x), y: Math.round(a.y + g + H * y), width: Math.round(W * w - g), height: Math.round(H * h - g) };
}
function watch(w) {
    if (!w.normalWindow) return;
    let moving = false, start = null;
    w.interactiveMoveResizeStarted.connect(() => { moving = w.move; start = copy(w.frameGeometry); });
    w.interactiveMoveResizeFinished.connect(() => {
        const was = snapped.get(w), cursor = workspace.cursorPos;
        snapped.delete(w);
        if (!moving || !w.moveable || !w.resizeable || w.fullScreen) return;
        moving = false;
        const now = w.frameGeometry;
        if (same(now, start)) { if (was) snapped.set(w, was); return; }       // Only a click, or Esc
        const screen = workspace.screenAt(cursor), to = place(cursor, screen, workspace.clientArea(KWin.MaximizeArea, screen, workspace.currentDesktop));
        // A maximized one got its old size back from KWin as it was dragged away
        const old = was && same(was.at, start), size = old ? was.before : copy(now);
        if (to === "maximize") { w.setMaximize(true, true); return; }
        if (to) {
            if (to.width < w.minSize.width || to.height < w.minSize.height) return;
            w.frameGeometry = to;
            snapped.set(w, { before: size, at: to });
        } else if (C.back && old) {
            // Its old size, still under the pointer
            const part = (cursor.x - now.x) / now.width;
            w.frameGeometry = { x: Math.round(cursor.x - part * size.width), y: now.y, width: size.width, height: size.height };
        }
    });
}
workspace.windowList().forEach(watch);
workspace.windowAdded.connect(watch);
workspace.windowRemoved.connect(w => snapped.delete(w));
