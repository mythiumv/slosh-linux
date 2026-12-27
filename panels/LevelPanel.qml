import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui
import "../core/spring.js" as Spring

// A drop that shows the volume or brightness while it changes. The blob is the level.
PanelWindow {
    id: root
    readonly property var now: Levels.now
    readonly property real wide: 290
    readonly property real tall: 54
    readonly property real room: 20         // Around the pill, for the bounce
    readonly property real damping: Math.max(1 - Config.v.bounce / 100, 0.1)
    readonly property var size: Spring.make(0)      // 0 is gone, 1 is there
    readonly property var head: Spring.make(0)      // Where the blob ends, 0 to 1
    property real grown: 0
    property real filled: 0
    property bool open: false
    property bool moving: false

    screen: Quickshell.screens.find(s => Config.v.screens.split(",").map(n => n.trim()).includes(s.name)) ?? Quickshell.screens[0]
    visible: open || moving
    color: "transparent"
    anchors { top: Config.v.edge === "top"; bottom: Config.v.edge !== "top" }
    margins {
        top: Config.v.edge === "top" ? Config.v.margin + Config.v.thickness + 20 : 0
        bottom: Config.v.edge === "bottom" ? Config.v.margin + Config.v.thickness + 20 : Config.v.edge === "top" ? 0 : 60
    }
    implicitWidth: wide + 2 * room
    implicitHeight: tall + 2 * room
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "slosh-level"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region {}
    function look() { return { open: open, visible: visible, now: now, filled: filled, serial: Levels.serial }; }

    Connections {
        target: Levels
        function onSerialChanged() {
            const v = root.now.off ? 0 : root.now.value;
            if (!root.visible) { Spring.snap(root.size, 0); Spring.snap(root.head, 0); }
            root.open = true;
            Spring.aim(root.size, 1000, 55, root.damping);
            Spring.aim(root.head, v * 1000, 45, root.damping);
            root.moving = true;
            away.restart();
        }
        function onOnChanged() { if (!Levels.on) root.leave(); }
    }
    Timer { id: away; interval: 1500; onTriggered: root.leave() }
    function leave() { open = false; Spring.aim(size, 0, 45, 1); moving = true; }
    FrameAnimation {
        running: root.moving
        onTriggered: {
            const dt = Config.v.animations ? Math.min(frameTime, 0.05) * Config.v.speed : 60;
            const a = Spring.step(root.size, dt), b = Spring.step(root.head, dt);
            root.grown = Math.max(root.size.x / 1000, 0);
            root.filled = root.head.x / 1000;
            root.moving = a || b;
        }
    }
    Goo {
        id: goo
        readonly property real w: Math.min(root.tall + (root.wide - root.tall) * root.grown, root.wide + root.room)
        readonly property real h: root.tall * Math.min(root.grown * 2, 1)
        readonly property real inset: Math.min(Config.v.blobInset, root.tall / 4)
        readonly property real dot: h - 2 * inset
        // Past either end it presses against the pill instead of leaving it
        readonly property real long: Math.max(dot * 0.8, Math.min(dot + (w - 2 * inset - dot) * root.filled, w - 2 * inset + 5))
        anchors.fill: parent
        visible: root.visible
        goo: Math.min(Config.v.goo, 6)
        corner: Config.v.corner >= 60 ? 999 : Config.v.corner
        sheen: Config.v.sheen
        borderWidth: Config.v.borderWidth
        borderColor: Config.v.borderColor
        shapes: h > 1 ? [Qt.vector4d(width / 2, height / 2, w / 2, h / 2)] : []
        blob: dot > 2 ? Qt.vector4d(width / 2 - w / 2 + inset + long / 2, height / 2, long / 2, dot / 2) : Qt.vector4d(0, 0, 0, 0)
        pillA: Qt.alpha(Config.v.pillColor, Config.v.pillOpacity)
        pillB: Config.v.pillGradient ? Qt.alpha(Config.v.pillColor2, Config.v.pillOpacity) : pillA
        blobColor: root.now?.off ? Config.v.blobColor : Tint.accent
    }
    Item {
        anchors.fill: parent
        opacity: Math.max(0, Math.min(root.grown * 2 - 1, 1))
        readonly property real side: width / 2 - goo.w / 2
        readonly property color ink: goo.blobColor.hslLightness > 0.55 ? "#111111" : "#ffffff"
        id: words
        Glyph { x: words.side + (root.tall - size) / 2; anchors.verticalCenter: parent.verticalCenter; size: 22; source: root.now?.icon ?? ""; color: words.ink }
        Txt {
            x: words.side + goo.w - width - 20; anchors.verticalCenter: parent.verticalCenter
            text: root.now?.text ?? ""; size: 14; font.weight: Font.DemiBold; font.features: ({ tnum: 1 })
            color: goo.inset + goo.long > goo.w - 20 - width / 2 ? words.ink : Config.v.textColor
        }
    }
}
