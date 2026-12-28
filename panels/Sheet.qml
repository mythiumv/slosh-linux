import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

// A panel that springs out of the bar. Clicking anywhere else closes it.
PanelWindow {
    id: root
    required property string name
    property bool typing: false
    property bool clearBar: false       // Lets the mouse through to the bar
    default property alias content: inside.data
    property alias behind: under.data   // Comes out from under the panel
    readonly property alias card: box
    property real jump: 26              // How far it springs
    property real wide: 300
    property real tall: 300
    readonly property bool open: Ui.sheet === name
    property real shown: 0
    readonly property string edge: Config.v.edge
    readonly property bool upright: edge === "left" || edge === "right"
    signal opened()

    screen: Ui.screen
    visible: open || shown > 0.01
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "slosh-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open && !clearBar ? (typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand) : WlrKeyboardFocus.None
    mask: Region {
        item: root.open ? all : null
        Region { item: root.clearBar ? barArea : null; intersection: Intersection.Subtract }
    }
    Item {
        id: barArea
        readonly property real deep: Config.v.margin + Config.v.thickness
        width: root.upright ? deep : parent.width
        height: root.upright ? parent.height : deep
        x: root.edge === "right" ? parent.width - deep : 0
        y: root.edge === "bottom" ? parent.height - deep : 0
    }

    onOpenChanged: { shown = open ? 1 : 0; if (open) { inside.forceActiveFocus(); opened(); } }
    Behavior on shown {
        enabled: Config.v.animations
        SpringAnimation { spring: root.open ? 5.5 : 9; damping: root.open ? 0.3 : 0.8; epsilon: 0.004 }
    }
    MouseArea { id: all; anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Ui.sheet = "" }
    Item { id: under; x: box.x; y: box.y; width: box.width; height: box.height; opacity: box.opacity; scale: box.scale; transformOrigin: box.transformOrigin }
    Rectangle {
        id: box
        readonly property real gap: Config.v.margin + Config.v.thickness + 10
        readonly property real slide: (1 - root.shown) * root.jump
        function fit(at, size, room) { return Math.max(8, Math.min(at - size / 2, room - size - 8)); }
        width: Math.min(root.wide, parent.width - 16)
        height: Math.min(root.tall, parent.height - (root.upright ? 16 : gap + 8))
        x: root.edge === "left" ? gap - slide : root.edge === "right" ? parent.width - width - gap + slide : fit(Ui.along, width, parent.width)
        y: root.edge === "top" ? gap - slide : root.edge === "bottom" ? parent.height - height - gap + slide : fit(Ui.along, height, parent.height)
        opacity: Math.max(0, Math.min(root.shown * 1.4, 1))
        scale: 0.94 + 0.06 * root.shown
        transformOrigin: ({ bottom: Item.Bottom, top: Item.Top, left: Item.Left, right: Item.Right })[root.edge]
        radius: Config.v.panelCorner
        color: Qt.alpha(Config.v.panelColor, Config.v.panelOpacity)
        border.width: Config.v.borderWidth
        border.color: Config.v.borderColor
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        FocusScope {
            id: inside
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Ui.sheet = ""
        }
    }
}
