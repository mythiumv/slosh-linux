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
    function step(dt) {
        const busy = [a, b, trail, spot].map(s => Spring.step(s, dt)).some(x => x);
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
        anchors.centerIn: parent
        // Columns without anything in them would still add spacing
        columns: root.bar.upright ? 1 : Math.max(Array.from(visibleChildren).filter(c => c.width > 0 && c.height > 0).length, 1)
        spacing: Config.v.moduleGap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        Repeater {
            model: root.modelData.modules
            Loader {
                id: slot
                required property string modelData
                readonly property bool own: modelData.startsWith("custom:")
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
