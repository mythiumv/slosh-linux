import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui
import "../core/spring.js" as Spring

// Your wallpapers side by side, cut diagonally, with accent colors above them
PanelWindow {
    id: root
    readonly property bool open: Ui.sheet === "wallpapers"
    readonly property var list: Walls.saved
    readonly property real damping: Math.max(1 - Config.v.bounce / 100, 0.1)
    property int index: 0
    property bool above: false      // The arrow keys are on the colors
    property int tone: 0
    property bool mixing: false     // Your own color
    readonly property string now: list[index] ?? ""

    // The strip
    readonly property real tall: Math.round(height * 0.5)
    readonly property real slant: tall * 0.24
    readonly property real wide: Math.min(tall * 1.35, width * 0.46) * (1 + popped)
    readonly property real narrow: Math.min(tall * 0.27, width * 0.085)
    readonly property real gap: 5
    readonly property var pos: Spring.make(0)
    readonly property var grow: Spring.make(0)
    readonly property var l: Spring.make(0)
    readonly property var r: Spring.make(0)
    readonly property var tilt: Spring.make(0)
    readonly property var pop: Spring.make(0)
    readonly property real fine: 500    // Springs stop within 0.05, which is a lot of a picture
    property real at: 0
    property real grown: 0
    property real popped: 0
    property real lean: slant           // More or less of it while it moves
    property real speed: 0              // Pictures a second
    property bool landing: false        // Let go of, and put on once it stops
    property real rise: 1
    property bool moving: false
    property real shown: 0
    // Left edge of a slice. The one in the middle is wide, and gives its width to the next as you scroll.
    function edge(i) { return width / 2 + ((i - at) * narrow + (wide - narrow) * (Math.min(Math.max(i - at, 0), 1) - 0.5) - narrow / 2) * grown; }

    // How far a slice still is from its place when the strip opens, every other one from below
    function away(i) {
        if (rise >= 1) return 0;
        const p = Math.min(Math.max((rise * 1000 - Math.min(Math.abs(i - at), 8) * 60) / 480, 0), 1) - 1;
        return -(2.2 * p * p * p + 1.2 * p * p) * (i % 2 ? 1 : -1) * height * 0.75;
    }
    NumberAnimation { id: rising; target: root; property: "rise"; from: 0; to: 1; duration: 1000 / Math.max(Config.v.speed, 0.1) }

    // The colors of the wallpaper in the middle
    readonly property var swatches: ["auto"].concat(Walls.accents(shades.colors), ["#ffffff", "mix"])
    readonly property int chosen: Config.v.accentSource === "wallpaper" ? 0 : Config.v.accentSource === "fixed" ? swatches.findIndex(s => s.toLowerCase() === String(Config.v.accent).toLowerCase()) : -1
    readonly property int spot: above ? tone : chosen
    readonly property real step: 52
    onSpotChanged: place()
    onSwatchesChanged: { tone = Math.min(tone, swatches.length - 1); place(); }

    function look() { return { open: open, index: index, at: at, count: list.length, now: now, above: above, swatches: swatches, chosen: chosen, mixing: mixing, moving: moving, dragging: drag.active, stride: stride, loaded: loaded(), edges: [edge(index), edge(index + 1)],
        top: strip.y, tall: tall, colors: [bar.x, bar.y] }; }
    function loaded() { let n = 0; for (let i = 0; i < slices.count; i++) if (slices.itemAt(i)?.ready) n++; return n; }

    screen: Ui.screen
    visible: open || shown > 0.01
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "slosh-wallpapers"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Behavior on shown { enabled: Config.v.animations; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    onOpenChanged: {
        shown = open ? 1 : 0;
        if (!open) {
            if (landing) set();
            Spring.aim(grow, 0.3 * fine, 70, 1); moving = true;
            return;
        }
        Walls.relist();
        above = false; mixing = false; turned = 0;
        index = Math.max(0, list.indexOf(Walls.current));
        Spring.snap(pos, index * fine); Spring.snap(grow, 0.3 * fine); Spring.aim(grow, fine, 90, damping + 0.1);
        Spring.snap(tilt, 0); Spring.snap(pop, 0); at = index; speed = 0; landing = false;
        if (Config.v.animations) rising.restart(); else { rising.stop(); rise = 1; }
        place(); moving = true; keys.forceActiveFocus();
    }
    // Stays on the same picture when the folder turns out to have changed
    property string held: ""
    onIndexChanged: held = now
    onListChanged: {
        const i = list.indexOf(held);
        index = Math.max(0, i >= 0 ? i : Math.min(index, list.length - 1));
        held = now; Spring.snap(pos, index * fine); moving = true;
    }
    function go(i) { landing = false; index = Math.min(Math.max(i, 0), Math.max(list.length - 1, 0)); Spring.aim(pos, index * fine, 95, damping + 0.15); moving = true; }

    // Dragging. One picture per stride keeps the one in the middle under the pointer.
    readonly property real stride: (wide + narrow) / 2
    property real grabbed: 0        // Where the strip and the pointer were
    property real grabbedX: 0
    function pull() {
        const to = grabbed + (grabbedX - drag.centroid.scenePosition.x) / stride, last = Math.max(list.length - 1, 0);
        Spring.snap(pos, (to < 0 ? to * 0.3 : to > last ? last + (to - last) * 0.3 : to) * fine);
        index = Math.min(Math.max(Math.round(to), 0), last);
    }
    function release() {
        if (!open || !list.length) return;
        const fling = Math.min(Math.max(speed, -30), 30);
        go(Math.round(at + fling * 0.22));
        pos.v = fling * fine; landing = true;
    }
    function set() {
        landing = false;
        if (now && now !== Walls.current) put();
    }
    function put() {
        Walls.apply(now);
        if (!Config.v.animations || !open) return;
        Spring.aim(pop, 0, 60, 0.3, 0.9 * fine); shine.restart(); moving = true;
    }
    function place() {
        const a = Math.max(spot, 0) * step, down = a > l.to, on = spot >= 0;
        Spring.aim(l, a + 6, down ? Config.v.blobTrail : Config.v.blobLead, damping);
        Spring.aim(r, on ? a + step - 6 : a + 6, down ? Config.v.blobLead : Config.v.blobTrail, damping);
        moving = true;
    }
    function pick(i) {
        const s = swatches[i];
        tone = i;
        if (s === "mix") { mixing = !mixing; return; }
        mixing = false;
        Walls.accent(s === "auto" ? "" : s);
    }
    function use(i) { go(i); if (now) put(); }
    property real turned: 0
    FrameAnimation {
        running: root.moving && root.visible
        onTriggered: {
            const dt = Config.v.animations ? Math.min(frameTime, 0.05) * Config.v.speed : 60;
            let busy = drag.active;
            if (drag.active) root.pull();
            for (const s of [root.pos, root.grow, root.l, root.r, root.tilt, root.pop]) busy = Spring.step(s, dt) || busy;
            const at = root.pos.x / root.fine;
            if (frameTime > 0) root.speed += ((at - root.at) / frameTime - root.speed) * Math.min(frameTime * 20, 1);
            if (Math.abs(root.speed) > 0.05 && (Config.v.animations || drag.active)) busy = true; else root.speed = 0;
            Spring.aim(root.tilt, Config.v.animations ? Math.min(Math.max(root.speed / 14, -0.6), 0.6) * root.fine : 0, 60, root.damping);
            root.at = at; root.grown = Math.max(root.grow.x / root.fine, 0); root.popped = root.pop.x / root.fine;
            root.lean = root.slant * (1 + root.tilt.x / root.fine);
            if (root.landing && Math.abs(at - root.index) < 0.04) { root.set(); busy = true; }
            const w = root.r.x - root.l.x;
            goo.blob = w < 4 ? Qt.vector4d(0, 0, 0, 0) : Qt.vector4d(20 + 8 + (root.l.x + root.r.x) / 2, 20 + 28, w / 2, 20);
            root.moving = busy;
        }
    }
    ColorQuantizer { id: shades; depth: 4; rescaleSize: 64
        // Not for every picture that flies past
        Binding on source { when: !drag.active && !root.landing; value: root.open && root.now ? Walls.url(root.now) : ""; restoreMode: Binding.RestoreNone }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        opacity: root.shown
        Keys.onPressed: e => {
            const by = e.key === Qt.Key_Right ? 1 : e.key === Qt.Key_Left ? -1 : 0, n = root.swatches.length;
            if (e.key === Qt.Key_Escape) { if (root.mixing) root.mixing = false; else Ui.sheet = ""; }
            else if (by && root.above) root.tone = (root.tone + by + n) % n;
            else if (by) root.go(root.index + by);
            else if (e.key === Qt.Key_Up && !root.above) { root.tone = Math.max(root.chosen, 0); root.above = true; }
            else if (e.key === Qt.Key_Down) root.above = false;
            else if (e.key === Qt.Key_Home) root.go(0);
            else if (e.key === Qt.Key_End) root.go(root.list.length - 1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { if (root.above) root.pick(root.tone); else root.use(root.index); }
        }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.6 }
        MouseArea {
            anchors.fill: parent
            onClicked: Ui.sheet = ""
            onWheel: e => { root.turned -= (e.angleDelta.y || -e.angleDelta.x) / 120; const by = Math.trunc(root.turned); if (by) { root.turned -= by; root.above = false; root.go(root.index + by); } }
        }

        // The strip. Slices lean, their pictures do not.
        Item {
            id: strip
            width: parent.width; height: root.tall
            y: Math.round((parent.height - height) / 2 + 40)
            scale: drag.active ? 0.97 : 1
            Behavior on scale { enabled: Config.v.animations; NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
            MouseArea { anchors.fill: parent; onWheel: e => e.accepted = false }    // A click on a divider closes nothing
            DragHandler {
                id: drag
                target: null
                yAxis.enabled: false
                cursorShape: Qt.ClosedHandCursor
                onActiveChanged: {
                    if (!active) return root.release();
                    root.above = false; root.landing = false; root.speed = 0;
                    root.grabbed = root.at; root.grabbedX = centroid.scenePressPosition.x; root.moving = true;
                }
            }
            Repeater {
                id: slices
                model: root.list
                Item {
                    id: slice
                    required property string modelData
                    required property int index
                    readonly property bool near: Math.abs(index - root.index) < 9 || Math.abs(index - root.at) < 9
                    readonly property bool ready: picture.status === Image.Ready
                    readonly property real from: near ? root.edge(index) : 0
                    readonly property real off: near ? root.away(index) : 0
                    x: from + root.gap / 2 - off * root.lean / root.tall; y: off; width: near ? Math.max(root.edge(index + 1) - from - root.gap, 0) : 0; height: root.tall
                    visible: near && x < root.width + root.slant * 2 && x + width > -root.slant * 2
                    clip: true
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean / root.tall, 0, root.lean / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    Rectangle { anchors.fill: parent; color: Config.v.cardColor }
                    Image {
                        id: picture
                        // Slower than its slice, as if further away
                        x: (slice.width - width) / 2 - Math.min(Math.max(slice.index - root.at, -1), 1) * root.narrow * 0.6; width: root.wide + root.slant * 2 + 30; height: root.tall
                        source: slice.near && root.visible ? Walls.url(slice.modelData) : ""
                        sourceSize.height: root.tall
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        opacity: ready ? 1 : 0
                        readonly property bool ready: status === Image.Ready
                        Behavior on opacity { enabled: Config.v.animations; NumberAnimation { duration: 160 } }
                        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, root.lean / root.tall, 0, -root.lean / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    }
                    Rectangle {
                        anchors.fill: parent; color: "#000000"
                        property real bright: over.containsMouse && !drag.active ? 0.75 : 0
                        Behavior on bright { enabled: Config.v.animations; NumberAnimation { duration: 140 } }
                        opacity: 0.42 * Math.min(Math.abs(slice.index - root.at), 1) * (1 - bright)
                    }
                    Rectangle {     // Light across the one that was just put on
                        visible: shine.running && slice.index === root.index
                        x: root.shone * (slice.width + width) - width; width: slice.width * 0.5; height: parent.height
                        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#00ffffff" } GradientStop { position: 0.5; color: "#66ffffff" } GradientStop { position: 1; color: "#00ffffff" } }
                    }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { root.above = false; root.use(slice.index); }
                        onWheel: e => e.accepted = false }
                }
            }
            // The dividers, which also give the slices smooth edges
            Repeater {
                model: root.list.length ? root.list.length + 1 : 0
                Rectangle {
                    required property int index
                    readonly property bool near: Math.abs(index - root.at) < 10
                    readonly property real lit: Math.max(0, 1 - Math.min(Math.abs(index - root.at), Math.abs(index - 1 - root.at)))
                    visible: near
                    readonly property real off: near ? root.away(index) : 0
                    x: near ? root.edge(index) - width / 2 - off * root.lean / root.tall : 0; y: off - 10; width: root.gap + 2; height: root.tall + 20; radius: width / 2
                    antialiasing: true
                    color: Qt.tint(Config.v.pillColor, Qt.alpha(Tint.accent, lit))
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean / root.tall, 0, root.lean / 2 + 10 * root.lean / root.tall, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                }
            }
        }

        // The colors
        Item {
            id: bar
            width: root.swatches.length * root.step + 16; height: 56
            anchors.horizontalCenter: parent.horizontalCenter
            y: strip.y - 100
            MouseArea { anchors.fill: parent }
            Goo {
                id: goo
                x: -20; y: -20; width: bar.width + 40; height: 96
                shapes: [Qt.vector4d(20 + bar.width / 2, 48, bar.width / 2, 28)]
                goo: Config.v.goo
                corner: 999
                sheen: Config.v.sheen
                borderWidth: Config.v.borderWidth
                borderColor: Config.v.borderColor
                pillA: Qt.alpha(Config.v.pillColor, Config.v.pillOpacity)
                pillB: Config.v.pillGradient ? Qt.alpha(Config.v.pillColor2, Config.v.pillOpacity) : pillA
                blobColor: Config.v.blobAccent ? Qt.alpha(Tint.accent, Config.v.blobOpacity) : Qt.alpha(Config.v.blobColor, Config.v.blobOpacity)
            }
            Repeater {
                model: root.swatches
                Item {
                    id: swatch
                    required property string modelData
                    required property int index
                    readonly property bool plain: modelData !== "auto" && modelData !== "mix"
                    x: 8 + index * root.step; width: root.step; height: 56
                    property real born: Config.v.animations ? 0 : 1
                    opacity: Math.min(born, 1)
                    transform: Translate { y: (1 - swatch.born) * 16 }
                    SequentialAnimation {
                        running: Config.v.animations
                        PauseAnimation { duration: swatch.index * 25 }
                        NumberAnimation { target: swatch; property: "born"; to: 1; duration: 260; easing.type: Easing.OutBack }
                    }
                    Rectangle {
                        visible: swatch.plain
                        anchors.centerIn: parent; width: 24; height: 24; radius: 12
                        color: swatch.plain ? swatch.modelData : "transparent"
                        border.width: 2; border.color: "#50000000"
                    }
                    Glyph { visible: !swatch.plain; anchors.centerIn: parent; size: 20; source: swatch.modelData === "auto" ? "folder-pictures-symbolic" : "color-picker-symbolic" }
                    scale: tap.pressed ? 0.85 : tap.containsMouse ? 1.12 : 1
                    Behavior on scale { enabled: Config.v.animations; NumberAnimation { duration: 100 } }
                    MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; onClicked: root.pick(swatch.index); onEntered: root.hinted = swatch.index; onExited: if (root.hinted === swatch.index) root.hinted = -1 }
                }
            }
        }
        // Your own color
        Rectangle {
            visible: root.mixing
            anchors.horizontalCenter: parent.horizontalCenter
            y: bar.y - height - 12
            width: 322; height: mixer.height + 32; radius: 20
            color: Config.v.panelColor
            MouseArea { anchors.fill: parent }
            Swatch { id: mixer; x: 16; y: 16; unfolded: true; value: Config.v.accent; onPicked: v => Walls.accent(v) }
        }
        Txt {
            id: caption
            anchors.horizontalCenter: parent.horizontalCenter
            y: strip.y + strip.height + 34
            onTextChanged: if (Config.v.animations) fresh.restart()
            transform: Translate { id: nudge }
            ParallelAnimation {
                id: fresh
                NumberAnimation { target: caption; property: "opacity"; from: 0.2; to: 1; duration: 180 }
                NumberAnimation { target: nudge; property: "y"; from: 8; to: 0; duration: 180; easing.type: Easing.OutCubic }
            }
            size: 15; color: "#ffffff"; font.weight: Font.Medium
            text: {
                const i = root.above ? root.tone : root.hinted, s = root.swatches[i];
                if (s) return s === "auto" ? "Accent from the wallpaper, whichever it is" : s === "mix" ? "A color of your own" : s;
                return Walls.problem || (!root.list.length ? "No wallpapers yet" : root.now === Walls.current ? "On your desktop" : root.now.slice(root.now.lastIndexOf("/") + 1));
            }
        }
        Btn { visible: !root.list.length; anchors.centerIn: parent; text: "Find some"; icon: "search-symbolic"; onClicked: { Ui.sheet = ""; Ui.openSettings("walls"); } }
    }
    property int hinted: -1
    property real shone: 0
    NumberAnimation { id: shine; target: root; property: "shone"; from: 0; to: 1; duration: 650; easing.type: Easing.InOutQuad }
}
