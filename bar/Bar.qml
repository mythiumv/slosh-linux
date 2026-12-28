import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui
import "../core/spring.js" as Spring
import "../core/schema.js" as Schema

PanelWindow {
    id: root
    readonly property var known: Schema.modules.map(m => m[0])
    required property string edge
    readonly property bool upright: edge === "left" || edge === "right"
    readonly property bool farEdge: edge === "bottom" || edge === "right"
    readonly property real span: upright ? height : width
    readonly property real thickness: Config.v.thickness
    readonly property real headroom: Math.max(Config.v.glow, 20) + 4
    readonly property real damping: Math.max(1 - Config.v.bounce / 100, 0.1)
    readonly property real reach: 14        // How far around it an item still counts
    readonly property alias strip: strip
    property bool typing: false     // The search bar is in use
    readonly property bool pointed: pointer.containsMouse
    property var hovered: null
    property var carried: null      // The app being dragged; the blob holds on to it
    onCarriedChanged: { findHovered(); updateHiding(); }
    property var targets: []

    color: "transparent"
    anchors {
        bottom: root.edge !== "top"
        top: root.edge !== "bottom"
        left: root.edge !== "right"
        right: root.edge !== "left"
    }
    implicitWidth: thickness + Config.v.margin + headroom
    implicitHeight: thickness + Config.v.margin + headroom
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "slosh"
    WlrLayershell.keyboardFocus: typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.layer: Config.v.layer === "overlay" ? WlrLayer.Overlay : Config.v.layer === "bottom" ? WlrLayer.Bottom : WlrLayer.Top
    WlrLayershell.exclusiveZone: Config.v.hide === "always" ? thickness + Config.v.margin + Config.v.windowGap : 0
    WlrLayershell.exclusionMode: Config.v.hide === "always" ? ExclusionMode.Normal : ExclusionMode.Ignore

    mask: Region { item: hit }
    IdleInhibitor { window: root; enabled: Quick.awake }
    BackgroundEffect.blurRegion: Ui.melt === 0 && Config.v.blur && Config.v.pillOpacity < 1 ? blurred : null
    Region { id: blurred; regions: blurPieces.instances }
    Variants {
        id: blurPieces
        model: root.blurShapes
        Region {
            required property var modelData
            x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
            radius: Math.min(Config.v.corner, Math.min(width, height) / 2)
        }
    }
    property var blurShapes: []

    // Targets

    property int numbers: 0
    function addTarget(t) { t.number = ++numbers; targets = targets.concat([t]); queueLayout(); }
    function removeTarget(t) {
        targets = targets.filter(x => x !== t);
        if (carried === t) carried = null;
        if (hovered === t) hovered = null;
        if (lastHome.target === t) lastHome.target = null;
        queueLayout();
    }
    function pillOf(t) {
        for (let p = t; p; p = p.parent) if (p.modelData?.side !== undefined && p.trail) return p;
        return null;
    }
    // Where a target will be once everything has settled
    function rangeOf(t) {
        const pill = pillOf(t);
        if (!pill || !pill.shown || !t.visible) return null;
        const p = t.mapToItem(pill, 0, 0), at = pill.start + (upright ? p.y : p.x) - pill.offsetOf(t);
        const size = upright ? t.height : t.width, pad = Config.v.blobPad;
        // Big targets must not poke out of their pill
        const low = pill.start + 4, high = pill.start + pill.length - 4;
        // Alone in its pill, Start is one round button
        if (t.place === "start" && pill.modelData.modules.length === 1) return { a: low, b: high, end: pill.side === "end", n: t.number };
        return { a: Math.max(at - pad, low), b: Math.min(at + size + pad, high), end: pill.side === "end", n: t.number };
    }

    // Layout

    property bool queued: false
    property real appRoom: 1e5
    function queueLayout() {
        if (queued) return;
        queued = true;
        Qt.callLater(layout);
    }
    function layout() {
        queued = false;
        if (span < 10) return;
        const all = [];
        for (let i = 0; i < pills.count; i++) if (pills.itemAt(i)) all.push(pills.itemAt(i));
        for (const p of all) p.settle();
        const gap = Config.v.pillGap, side = Config.v.sideMargin;
        const of = s => all.filter(p => p.side === s);
        let left = side, right = span - side;
        for (const p of of("start")) {
            p.place(left, p.wanted, p.wanted > 0);
            if (p.wanted > 0) left += p.wanted + gap;
        }
        for (const p of of("end").reverse()) {
            p.place(right - p.wanted, p.wanted, p.wanted > 0);
            if (p.wanted > 0) right -= p.wanted + gap;
        }
        // The middle gives way when there is no room for it
        let middle = of("center").filter(p => p.wanted > 0);
        const sum = list => list.reduce((s, p) => s + p.wanted, 0) + gap * Math.max(list.length - 1, 0);
        while (middle.length && sum(middle) > right - left) middle.pop();
        let at = Math.min(Math.max((span - sum(middle)) / 2, left), right - sum(middle));
        for (const p of of("center")) {
            const fits = middle.includes(p);
            p.place(at, p.wanted, fits);
            if (fits) at += p.wanted + gap;
        }
        // What is left for the apps, with room for the search bar to open
        const apps = targets.filter(t => t.drags && t.visible).reduce((s, t) => s + (upright ? t.height : t.width), 0);
        const sides = all.filter(p => p.side !== "center" && p.wanted > 0);
        const spare = !upright && !typing && targets.some(t => t.place === "search") ? Config.v.searchGrow : 0;
        appRoom = Math.max(span - 2 * side - sum(sides) - spare + apps, 0);
        findHovered();
        updateBlob();
        const line = lineOf(0), out = [];
        for (const p of all) if (p.shown && !p.clear)
            out.push(upright ? { x: line - thickness / 2, y: p.start, w: thickness, h: p.length }
                             : { x: p.start, y: line - thickness / 2, w: p.length, h: thickness });
        if (JSON.stringify(out) !== JSON.stringify(blurShapes)) blurShapes = out;
    }
    onSpanChanged: queueLayout()
    Connections {
        target: Config
        function onVChanged() { root.queueLayout(); root.wake(); }
    }

    // Hover

    // Gaps between icons belong to the nearest one
    function nearest(at) {
        let best = null, near = reach;
        for (const t of targets) {
            const r = t.blobbed ? rangeOf(t) : null;
            if (!r) continue;
            const d = Math.max(r.a - at, at - r.b, 0);
            if (d < near) { near = d; best = t; }
        }
        return best;
    }
    function findHovered() {
        const best = carried ?? (pointer.containsMouse ? nearest(upright ? pointer.mouseY : pointer.mouseX) : null);
        if (hovered !== best) hovered = best;
    }

    // Blob

    readonly property var bl: Spring.make(0)
    readonly property var br: Spring.make(0)
    readonly property var squeeze: Spring.make(0)
    readonly property var away: Spring.make(0)      // 1 is hidden past the edge
    property real blobSize: 0
    property real blobFrom: 0       // Where it is drawn right now
    property real blobTo: 0
    property var aimed: null
    property var lastHome: ({ target: null })
    property bool homeIsStart: true
    property var flight: null

    // Opened by keys alone and not part of anything on the bar, so the blob stays where it is
    readonly property bool floating: Ui.sheet === "clipboard" || Ui.sheet === "emoji"
    readonly property var sheetPlaces: ({ telemetry: "stats", launcher: "start", search: "search", tray: "tray", quick: "quick", clipboard: "quick", emoji: "quick", calendar: "clock" })
    // A panel opened by a command comes out of its place on the bar too
    function anchorSheet() {
        if (!Ui.sheet || Ui.sheet === "search" || Ui.from || Ui.screen !== screen) return;
        const t = targets.find(t => t.place === sheetPlaces[Ui.sheet]);
        if (t && rangeOf(t)) Ui.along = t.middle();
    }
    function home() {
        const start = targets.find(t => t.place === "start");
        if (Ui.sheet && !floating && Ui.screen === screen) {         // Stays where the open panel belongs
            const from = targets.includes(Ui.from) ? Ui.from : targets.find(t => t.place === sheetPlaces[Ui.sheet]);
            const r = from?.blobbed ? rangeOf(from) : null;
            if (r) return r;
        }
        if (Config.v.blobHome === "nothing") return null;
        if (Config.v.blobHome === "focused app") {
            const f = targets.find(t => t.focused && rangeOf(t));
            if (f) {
                homeTimer.stop();
                homeIsStart = false;
                lastHome.target = f;
                return rangeOf(f);
            }
            // Focus is briefly nowhere while switching apps; don't dart to Start
            if (!homeIsStart && lastHome.target && rangeOf(lastHome.target)) {
                // Such a popup takes the keyboard, not the app's place
                if (floating) homeTimer.stop(); else if (!homeTimer.running) homeTimer.start();
                return rangeOf(lastHome.target);
            }
        }
        // On a Start without background the blob only comes when it is pointed at
        return start && !(pillOf(start)?.clear && Config.v.blobHome !== "start") ? rangeOf(start) : null;
    }
    function updateBlob(mayLaunch) {
        if (!Config.v.blob) { aimed = null; wake(); return; }
        const rest = home();
        let wanted = hovered ? rangeOf(hovered) : rest;
        if (!wanted) {              // Shrinks away where it is
            if (aimed && !aimed.gone) hop({ a: (aimed.a + aimed.b) / 2, b: (aimed.a + aimed.b) / 2, end: aimed.end, gone: true });
            return;
        }
        if (!aimed || aimed.gone) {
            Spring.snap(bl, (wanted.a + wanted.b) / 2);
            Spring.snap(br, (wanted.a + wanted.b) / 2);
            hop(wanted);
            return;
        }
        // Only slingshot once the cursor has settled on the other side
        // Shorter ways go straight across
        const far = Math.abs(wanted.a + wanted.b - aimed.a - aimed.b) / 2 > span * 2 / 3;
        const crosses = far && wanted.end !== aimed.end && Config.v.slingshot && Config.v.animations;
        if (crosses && !flight && !mayLaunch) {
            if (!launchTimer.running) launchTimer.start();
            if (!rest || rest.end !== aimed.end) return;
            wanted = rest;
        } else launchTimer.stop();
        if (wanted.a === aimed.a && wanted.b === aimed.b) return;
        if (flight) { aimed = wanted; return; }     // arrive() picks it up
        if (wanted.end !== aimed.end && crosses) launch(wanted);
        else hop(wanted);
    }
    function hop(to) {
        // The edge facing the way it goes leads, the other catches up
        const ahead = to.a > bl.to, lead = Config.v.blobLead, trail = Config.v.blobTrail;
        // When what it rests on moves or grows, it goes along with the pill
        const same = aimed && !aimed.gone && aimed.n === to.n && !to.gone;
        Spring.aim(bl, to.a, same ? Config.v.spring : ahead ? trail : lead, damping);
        Spring.aim(br, to.b, same ? Config.v.spring : ahead ? lead : trail, damping);
        blobSize = to.b - to.a;
        aimed = to;
        wake();
    }
    // The bar is a loop: the blob is pulled back, shot off the near screen edge,
    // and comes in from the opposite one.
    function launch(to) {
        const back = to.end;
        flight = { t: 0, back: back, a: bl.x, b: br.x, kicked: false };
        aimed = to;
        wake();
    }
    function fly(dt) {
        const f = flight, total = Config.v.flight, run = total * 0.69, late = total * 0.28;
        f.t += dt * 1000;
        const out = f.back ? -70 : span + 70;
        const at = (from, delay) => {
            return from + (out - from) * Spring.bezier((f.t - delay) / run, 0.6, -0.35, 0.85, 0.5);
        };
        Spring.snap(bl, at(f.a, f.back ? 0 : late));
        Spring.snap(br, at(f.b, f.back ? late : 0));
        if (!f.kicked && f.t > total * 0.41) { f.kicked = true; recoil(f.back); }
        if (f.t < total) return;
        flight = null;
        const from = f.back ? span + 70 : -70, soft = damping * 0.75;
        Spring.snap(bl, from);
        Spring.snap(br, from);
        blobSize = aimed.b - aimed.a;
        // The tail hangs on to the edge, stretches, then snaps in
        Spring.aim(bl, aimed.a, f.back ? 50 : 60, soft, 0, f.back ? 0 : total * 0.45);
        Spring.aim(br, aimed.b, f.back ? 60 : 50, soft, 0, f.back ? total * 0.45 : 0);
        recoil(!f.back);
    }
    // Kicks the outermost pill toward the screen edge so the two connect
    function recoil(first) {
        let pill = null;
        for (let i = 0; i < pills.count; i++) {
            const p = pills.itemAt(i);
            if (p?.shown && (!pill || (first ? p.start < pill.start : p.start > pill.start))) pill = p;
        }
        if (!pill) return;
        const s = first ? pill.a : pill.b;
        Spring.aim(s, s.to, 90, damping, (first ? -1 : 1) * Config.v.recoil);
    }
    function press(down) {
        Spring.aim(squeeze, down ? Config.v.press : 0, 40, damping);
        wake();
    }
    onHoveredChanged: updateBlob()
    Connections { target: Ui; function onSheetChanged() { root.anchorSheet(); root.updateBlob(); root.updateHiding(); } }
    Timer { id: homeTimer; interval: 180; onTriggered: { root.homeIsStart = true; root.updateBlob(); } }
    Timer { id: launchTimer; interval: Config.v.slingshotDelay; onTriggered: root.updateBlob(true) }

    // Hiding

    readonly property bool hides: Config.v.hide === "auto-hide"
    property bool hidden: false
    function updateHiding() {
        const stay = !hides || carried || pointer.containsMouse || (Ui.sheet !== "" && Ui.screen === screen);
        if (stay) { hideTimer.stop(); setHidden(false); }
        else hideTimer.restart();
    }
    function setHidden(yes) {
        hidden = yes;
        Spring.aim(away, yes ? 1 : 0, yes ? 60 : 50, yes ? 1 : damping);
        wake();
    }
    onHidesChanged: updateHiding()
    Timer { id: hideTimer; interval: Config.v.hideDelay; onTriggered: root.setHidden(true) }

    // Frames only run while something moves

    property bool moving: true
    property int serial: 0
    function wake() { moving = true; }
    // Middle of the pills across the window
    function lineOf(hiddenBy) {
        const depth = Config.v.margin + thickness / 2 - hiddenBy * (thickness + Config.v.margin + 30);
        return farEdge ? (upright ? width : height) - depth : depth;
    }
    // Melting: the pills run into each other and sink to the edge of the screen, where they bubble
    property real simmer: 0
    function puddle(shapes, dt) {
        const m = Ui.melt, k = Math.min(Math.max(m, 0), 1), low = 11, flat = farEdge ? (upright ? width : height) - low : low;
        const mix = (a, b, t) => a + (b - a) * t, make = (at, over, half, tall) => upright ? Qt.vector4d(over, at, tall, half) : Qt.vector4d(at, over, half, tall);
        simmer += dt;
        const rest = shapes.map(s => upright ? { at: s.y, over: s.x, half: s.w, tall: s.z } : { at: s.x, over: s.y, half: s.z, tall: s.w }).sort((a, b) => a.at - b.at);
        if (!rest.length) rest.push({ at: span / 2, over: flat, half: 0, tall: 0 });
        const out = rest.map((s, i) => {
            const before = rest[i - 1], after = rest[i + 1];
            const from = before ? (before.at + before.half + s.at - s.half) / 2 - 16 : -20, to = after ? (s.at + s.half + after.at - after.half) / 2 + 16 : span + 20;
            const a = mix(s.at - s.half, from, k), b = mix(s.at + s.half, to, k);
            return make((a + b) / 2, mix(s.over, flat, m), (b - a) / 2, Math.max(mix(s.tall, low, m), 2));
        });
        for (let i = 0; out.length < 12; i++) {
            const t = simmer * (0.55 + i % 3 * 0.17) + i * 0.37, up = t % 1, at = span * (((i * 0.618 + Math.floor(t) * 0.27) % 1) * 0.94 + 0.03);
            const size = (7 + i % 4 * 3) * Math.sin(Math.PI * up) * k * k;
            if (size < 1) { out.push(Qt.vector4d(0, 0, 0, 0)); continue; }
            out.push(make(at, flat + (farEdge ? -1 : 1) * (4 + up * 22), size, size));
        }
        return out;
    }
    function step(dt) {
        const passed = Math.min(dt, 0.05);
        dt = Config.v.animations ? Math.min(dt, 0.05) * Config.v.speed : 60;
        let busy = false;
        for (let i = 0; i < pills.count; i++) busy = pills.itemAt(i)?.step(dt) || busy;
        if (flight) { fly(dt); busy = true; }
        for (const s of flight ? [squeeze, away] : [bl, br, squeeze, away]) busy = Spring.step(s, dt) || busy;

        const line = lineOf(away.x), shapes = [];
        for (let i = 0; i < pills.count; i++) {
            const p = pills.itemAt(i);
            if (p && !p.clear && p.b.x - p.a.x > 1) shapes.push(p.shape(line));
        }
        if (upright) strip.x = line - thickness / 2; else strip.y = line - thickness / 2;
        goo.shapes = Ui.melt !== 0 ? puddle(shapes, passed) : shapes;
        // The two edges can cross while bouncing, so it never gets too thin
        const wide = Math.abs(br.x - bl.x), dry = Math.max(1 - Math.max(Ui.melt, 0) * 2.5, 0), size = (Math.max(wide, blobSize * 0.6) - 2 * squeeze.x) * dry;
        const mid = (bl.x + br.x) / 2, tall = dry * thickness - 2 * Config.v.blobInset - 2 * squeeze.x
            - Math.min(Math.max((wide - blobSize) * Config.v.blobThin / 100, 0), thickness * 0.45);
        goo.blob = !aimed || size < 2 || tall < 2 ? Qt.vector4d(0, 0, 0, 0)
            : upright ? Qt.vector4d(line, mid, tall / 2, size / 2) : Qt.vector4d(mid, line, size / 2, tall / 2);
        blobFrom = goo.blob.z > 0 ? mid - size / 2 : 0;
        blobTo = goo.blob.z > 0 ? mid + size / 2 : 0;
        moving = busy;
    }
    Connections { target: Ui; function onMeltChanged() { root.wake(); } }
    FrameAnimation { running: root.moving || Ui.melt !== 0; onTriggered: root.step(frameTime) }

    Goo {
        id: goo
        anchors.fill: parent
        upright: root.upright
        // Neighbors must not melt together while they rest
        goo: Config.v.pillGap < 4 ? Config.v.goo : Math.min(Config.v.goo, Config.v.pillGap / 1.6)
        corner: Config.v.corner >= 60 ? 999 : Config.v.corner
        sheen: Config.v.sheen
        borderWidth: Config.v.borderWidth
        borderColor: Config.v.borderColor
        glow: Config.v.glow * Math.min(Math.max(1 - Ui.melt * 2, 0), 1)
        glowColor: Qt.alpha(Config.v.glowColor, Config.v.glowOpacity)
        pillA: Qt.alpha(Config.v.pillColor, Config.v.pillOpacity)
        pillB: Config.v.pillGradient ? Qt.alpha(Config.v.pillColor2, Config.v.pillOpacity) : Qt.alpha(Config.v.pillColor, Config.v.pillOpacity)
        // While melted, the new color flows in from one end
        Behavior on pillA { enabled: Ui.melt !== 0; ColorAnimation { duration: 350 } }
        Behavior on pillB { enabled: Ui.melt !== 0; SequentialAnimation { PauseAnimation { duration: 250 } ColorAnimation { duration: 400 } } }
        blobColor: Config.v.blobAccent ? Qt.alpha(Tint.accent, Config.v.blobOpacity) : Qt.alpha(Config.v.blobColor, Config.v.blobOpacity)
    }

    // What takes the mouse: the bar down to the screen edge, or a sliver of it
    Item {
        id: hit
        readonly property real deep: root.hidden ? 2 : root.thickness + Config.v.margin
        width: root.upright ? deep : parent.width
        height: root.upright ? parent.height : deep
        x: root.edge === "right" ? parent.width - deep : 0
        y: root.edge === "bottom" ? parent.height - deep : 0
    }
    // Around everything else, so it knows the cursor wherever it is on the bar.
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onContainsMouseChanged: { root.findHovered(); root.updateHiding(); }
        onPositionChanged: root.findHovered()
        Item {
            id: strip
            opacity: Math.max(1 - Math.max(Ui.melt, 0) * 3, 0)
            width: root.upright ? root.thickness : parent.width
            height: root.upright ? parent.height : root.thickness
            Repeater {
                id: pills
                model: {
                    const l = JSON.parse(Config.layoutText), out = [];
                    for (const side of ["start", "center", "end"]) for (const m of l[side]) out.push({ side: side, modules: m });
                    return out.slice(0, 12);
                }
                Pill { bar: root }
            }
        }
    }

    PopupWindow {
        id: tip
        readonly property string words: root.carried ? "" : root.hovered?.tip ?? ""
        property bool ready: false
        property var owner: null
        // New words for what is still pointed at, such as the volume, show at once
        onWordsChanged: { if (ready && words !== "" && owner === root.hovered) return; ready = false; owner = root.hovered; tipTimer.restart(); }
        visible: ready && words !== "" && Config.v.tooltips && Ui.sheet === ""
        color: "transparent"
        implicitWidth: bubble.width
        implicitHeight: bubble.height
        anchor.window: root
        anchor.rect: {
            if (!ready || !root.hovered) return Qt.rect(0, 0, 1, 1);
            const m = root.hovered.middle(), deep = root.thickness + Config.v.margin + 6;
            return root.edge === "bottom" ? Qt.rect(m, root.height - deep, 1, 1) : root.edge === "top" ? Qt.rect(m, deep, 1, 1)
                : root.edge === "left" ? Qt.rect(deep, m, 1, 1) : Qt.rect(root.width - deep, m, 1, 1);
        }
        anchor.edges: root.edge === "bottom" ? Edges.Top : root.edge === "top" ? Edges.Bottom : root.edge === "left" ? Edges.Right : Edges.Left
        anchor.gravity: anchor.edges
        Timer { id: tipTimer; interval: 450; onTriggered: tip.ready = true }
        Rectangle {
            id: bubble
            width: label.width + 24
            height: label.height + 12
            radius: Math.min(height / 2, 14)
            color: Config.v.panelColor
            border.color: Config.v.cardColor
            Txt { id: label; anchors.centerIn: parent; text: tip.words; width: Math.min(implicitWidth, 360) }
        }
    }
}
