import QtQuick
import qs.core
import qs.services

// A thick slider with its icon inside
Rectangle {
    id: root
    property var spec: ({})
    readonly property real value: Math.max(0, Math.min(spec.value ?? 0, 1))
    readonly property bool dimmed: spec.off ?? false
    property real shown: area.pressed && area.moved ? value : gliding.value
    readonly property Springy gliding: Springy { from: root.value; to: root.value; period: 34; damping: 0.85; enabled: Config.v.animations && !area.pressed }
    readonly property real filled: height + (width - height) * shown
    readonly property color solid: dimmed ? Qt.lighter(Config.v.cardColor, 1.7) : Tint.accent
    readonly property color ink: solid.hslLightness > 0.55 ? "#111111" : "#ffffff"
    radius: height / 2
    color: Config.v.cardColor
    opacity: spec.usable ?? true ? 1 : 0.4
    Rectangle { width: Math.max(root.filled, parent.height); height: parent.height; radius: height / 2; color: root.solid }
    Glyph { x: (root.height - size) / 2; anchors.verticalCenter: parent.verticalCenter; size: 22; source: root.spec.icon ?? ""; color: root.ink }
    // The name, cut where the fill ends: one color on it, the other beside it
    Repeater {
        model: 2
        Item {
            required property int index
            readonly property real edge: Math.max(root.filled, root.height)
            x: index ? edge : 0
            width: index ? root.width - edge : edge; height: root.height
            clip: true
            Txt {
                x: root.height + 8 - parent.x; anchors.verticalCenter: parent.verticalCenter
                width: root.width - root.height - 8 - amount.width - 24
                text: root.spec.name ?? ""
                color: parent.index ? Config.v.textColor : root.ink
            }
        }
    }
    Amount { id: amount; anchors.right: parent.right; anchors.rightMargin: (parent.height - height) / 2; anchors.verticalCenter: parent.verticalCenter; text: root.spec.text ?? "" }
    MouseArea {
        id: area
        property bool moved: false
        property real from: 0
        property real rolled: 0
        anchors.fill: parent
        enabled: root.spec.usable ?? true
        preventStealing: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        function put(x) { moved = true; root.spec.slide(Math.max(0, Math.min((x - root.height / 2) / (width - root.height), 1))); }
        onPressed: e => { moved = false; from = e.x; if (e.button === Qt.LeftButton && e.x > root.height) put(e.x); }
        onPositionChanged: e => { if (pressedButtons & Qt.LeftButton && (moved || Math.abs(e.x - from) > 4)) put(e.x); }
        onClicked: e => { if (e.button === Qt.RightButton) root.spec.more(); else if (!moved) root.spec.press(); }
        onWheel: e => {
            rolled += e.angleDelta.y || e.angleDelta.x;
            const steps = Math.trunc(rolled / 120);
            if (steps) { rolled -= steps * 120; root.spec.slide(Math.max(0, Math.min(root.value + steps * 0.05, 1))); }
        }
    }
}
