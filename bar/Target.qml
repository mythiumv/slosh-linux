import QtQuick
import qs.core
import qs.services

// Something the blob can rest on. It registers itself with the bar, which
// decides what is hovered.
Item {
    id: root
    required property var bar
    property string place: ""       // Key in Schema.actionPlaces
    property bool focused: false    // The blob's home
    property bool blobbed: true
    property string tip: ""
    property int number: 0          // Given by the bar, tells targets apart
    property bool custom: false     // Handles its gestures itself
    property bool swaps: false      // Ctrl+click is a gesture of its own
    signal gesture(string name)
    property bool drags: false      // Can be dragged along the bar
    signal dragged(string phase, var area, var mouse)       // "start", "move", "end"
    readonly property bool carried: bar.carried === root
    readonly property bool hovered: bar.hovered === root
    readonly property bool held: area.pressed && !bar.carried
    readonly property real grow: growing.value
    readonly property Springy growing: Springy {
        to: root.carried ? 1.12 : root.held ? 0.86 : !root.hovered ? 1 : root.place === "start" ? Config.v.startZoom : Config.v.hoverZoom
        enabled: Config.v.animations
        damping: root.bar?.damping ?? 1
    }

    // Middle of this item along the screen edge, for panels that open from it
    function middle() {
        const p = mapToItem(bar.strip, width / 2, height / 2);
        return bar.upright ? p.y : p.x;
    }
    function fire(name) {
        if (Ui.sheet === "search" && place !== "search") Ui.sheet = "";
        Ui.asking = root;
        if (custom) gesture(name);
        else Actions.fire(place, name, bar, middle());
        Ui.asking = null;
    }

    onFocusedChanged: bar?.queueLayout()
    onBlobbedChanged: bar?.queueLayout()
    onWidthChanged: bar?.queueLayout()
    onHeightChanged: bar?.queueLayout()
    onXChanged: bar?.queueLayout()
    onYChanged: bar?.queueLayout()
    onVisibleChanged: bar?.queueLayout()
    Component.onCompleted: bar.addTarget(root)
    Component.onDestruction: bar.removeTarget(root)

    MouseArea {
        id: area
        property real rolled: 0
        property bool dragging: false
        property bool moved: false      // A drag must not end in a click
        property point from
        function drop() { if (dragging) { dragging = false; root.dragged("end", area, null); } }
        onPressed: e => { moved = false; from = Qt.point(e.x, e.y); }
        onPositionChanged: e => {
            if (!root.drags || !(pressedButtons & Qt.LeftButton)) return;
            if (!moved && Math.abs(root.bar.upright ? e.y - from.y : e.x - from.x) > 7) {
                moved = dragging = true;
                root.dragged("start", area, from);
            }
            if (dragging) root.dragged("move", area, e);
        }
        onReleased: drop()
        onCanceled: drop()
        Component.onDestruction: drop()
        anchors.fill: parent
        anchors.margins: -root.bar.reach
        // A click goes to what the blob is on, also between two items
        containmentMask: root.blobbed && !root.bar.carried ? nearest : null
        QtObject {
            id: nearest
            function contains(at: point): bool {
                const p = area.mapToItem(root.bar.strip, at.x, at.y);
                return root.bar.nearest(root.bar.upright ? p.y : p.x) === root;
            }
        }
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onPressedChanged: root.bar.press(pressed)
        onClicked: e => { if (!moved) root.fire(e.button === Qt.LeftButton ? (root.swaps && e.modifiers & Qt.ControlModifier ? "ctrl" : "left") : e.button === Qt.MiddleButton ? "middle" : "right"); }
        onWheel: e => {
            // Touchpads send many small steps
            const by = e.angleDelta.y || e.angleDelta.x;
            if (by * rolled < 0) rolled = 0;
            rolled += by;
            while (Math.abs(rolled) >= 120) {
                root.fire(rolled > 0 ? "up" : "down");
                rolled -= Math.sign(rolled) * 120;
            }
        }
    }
}
