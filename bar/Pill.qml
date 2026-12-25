import QtQuick
import qs.core
import "../core/spring.js" as Spring

// One pill: the modules in it, and the springs of its two edges.
Item {
    id: root
    required property var bar
    required property var modelData     // { side, modules }
    readonly property string side: modelData.side
    readonly property real content: bar.upright ? flow.height : flow.width
    // Start without a background: only the blob is drawn there
    readonly property bool clear: Config.v.startClear && modelData.modules.length === 1 && modelData.modules[0] === "start"
    readonly property real wanted: content < 1 ? 0 : Math.max(content + 2 * Config.v.pillPad, Config.v.thickness)

    // Along the edge, in bar coordinates
    property real start: 0
    property real length: 0
    property bool shown: false
    property bool placed: false
    readonly property var a: Spring.make(0)
    readonly property var b: Spring.make(0)
    readonly property var trail: Spring.make(0)
    readonly property var spot: Spring.make(0)      // Where the content is; a kick only moves the background

    function place(at, size, show) {
        if (show && !shown) {       // Grows from its middle
            for (const s of [a, b, trail]) Spring.snap(s, at + size / 2);
            Spring.snap(spot, at);
        }
        if (show && (!shown || at !== start || size !== length)) {
            start = at;
            length = size;
            aim(at, at + size, Config.v.spring, bar.damping);
            Spring.aim(spot, at, Config.v.spring, bar.damping);
        } else if (!show && shown) {
            aim(start + length / 2, start + length / 2, Config.v.spring, 1);
        }
        shown = show;
        placed = true;
    }
    function aim(from, to, period, damping) {
        Spring.aim(a, from, period, damping);
        Spring.aim(b, to, period, damping);
        Spring.aim(trail, side === "end" ? from : to, period * 1.7, 1);
        bar.wake();
    }
    // Modules move with the same spring as the pill's edges, started in the same
    // frame, so everything in a pill stays together while it grows.
    function slots() { const l = []; for (let i = 0; i < modules.count; i++) if (modules.itemAt(i)) l.push(modules.itemAt(i)); return l; }
    function settle() {
        flow.forceLayout();
        for (const s of slots()) s.settle();
    }
    function offsetOf(t) { for (let p = t; p && p !== root; p = p.parent) if (p.glide) return p.offset; return 0; }
    function step(dt) {
        let busy = [a, b, trail, spot].map(s => Spring.step(s, dt)).some(x => x);
        for (const s of slots()) busy = s.step(dt) || busy;
        if (bar.upright) y = spot.x; else x = spot.x;
        return busy;
    }
    // Rounded box for the shader
    function shape(line) {
        const half = Math.max(b.x - a.x, 0) / 2, mid = (a.x + b.x) / 2;
        const lag = Math.abs((side === "end" ? a.x : b.x) - trail.x) * Config.v.wobble / 100;
        const across = Config.v.thickness / 2 - Math.min(lag, Config.v.thickness * 0.15) / 2;
        return bar.upright ? Qt.vector4d(line, mid, across, half) : Qt.vector4d(mid, line, half, across);
    }

    width: bar.upright ? Config.v.thickness : length
    height: bar.upright ? length : Config.v.thickness
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { enabled: Config.v.animations; NumberAnimation { duration: root.shown ? 250 : 80 } }
    onWantedChanged: bar?.queueLayout()
    Component.onCompleted: bar?.queueLayout()

    Grid {
        id: flow
        // Not centered, or it would jump whenever the pill's length lags a frame behind
        readonly property real edge: Math.max(Config.v.pillPad, (Config.v.thickness - (root.bar.upright ? height : width)) / 2)
        x: root.bar.upright ? (parent.width - width) / 2 : edge
        y: root.bar.upright ? edge : (parent.height - height) / 2
        // Columns without anything in them would still add spacing
        columns: root.bar.upright ? 1 : Math.max(Array.from(visibleChildren).filter(c => c.width > 0 && c.height > 0).length, 1)
        spacing: Config.v.moduleGap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        Repeater {
            id: modules
            model: root.modelData.modules
            Loader {
                id: slot
                required property string modelData
                readonly property bool own: modelData.startsWith("custom:")
                readonly property var glide: Spring.make(0)     // Its start in the pill
                readonly property var grow: Spring.make(0)      // Its length
                readonly property real at: root.bar.upright ? y : x
                readonly property real length: root.bar.upright ? height : width
                property bool seen: false
                property real offset: 0     // How far it is drawn from its place
                function show() { offset = glide.x - at; if (item?.drawn !== undefined) item.drawn = grow.x; }
                function settle() {
                    if (!visible || !root.shown) seen = false;
                    else if (!seen) { Spring.snap(glide, at); Spring.snap(grow, length); seen = true; }
                    else {
                        if (glide.to !== at) Spring.aim(glide, at, Config.v.spring, root.bar.damping);
                        if (grow.to !== length) Spring.aim(grow, length, Config.v.spring, root.bar.damping);
                        root.bar.wake();
                    }
                    if (!seen) { Spring.snap(glide, at); Spring.snap(grow, length); }
                    show();
                }
                function step(dt) {
                    const moved = Spring.step(glide, dt), grown = Spring.step(grow, dt);
                    show();
                    return moved || grown;
                }
                onAtChanged: { offset = seen ? glide.x - at : 0; root.bar.queueLayout(); }
                onLengthChanged: root.bar.queueLayout()
                transform: Translate { x: root.bar.upright ? 0 : slot.offset; y: root.bar.upright ? slot.offset : 0 }
                visible: status === Loader.Ready && item.implicitWidth > 0 && item.implicitHeight > 0
                Component.onCompleted: {
                    const file = own ? "Custom" : modelData.charAt(0).toUpperCase() + modelData.slice(1);
                    if (!own && !root.bar.known.includes(modelData)) return;
                    const props = { bar: root.bar };
                    if (own) props.name = modelData.slice(7);
                    setSource("modules/" + file + "Module.qml", props);
                }
            }
        }
    }
}
