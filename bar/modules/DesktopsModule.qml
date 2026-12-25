import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

import "../../core/spring.js" as Spring
// Virtual desktops. The active dot stretches between places while it moves.
Target {
    id: root
    readonly property bool on: Desktops.count > 1 || Config.v.dotsAlways
    readonly property real gap: Config.v.dotGap
    readonly property real dot: Config.v.dotSize
    readonly property real room: (Desktops.count - 1) * gap + dot
    // Across the bar while they fit, else along it
    readonly property bool across: room <= Config.v.thickness - 12
    readonly property bool stacked: across !== bar.upright
    place: "desktops"
    custom: true
    blobbed: false
    tip: ""
    implicitWidth: on ? (stacked ? dot + 12 : room + 12) : 0
    implicitHeight: on ? (stacked ? room + 8 : dot + 12) : 0
    onGesture: name => {
        if (name !== "left" || Actions.chosen("desktops", "left").do !== "nothing") Actions.fire("desktops", name, bar, middle());
    }
    property real head: Desktops.current * gap
    property real tail: Desktops.current * gap
    Behavior on head { enabled: Config.v.animations; SpringAnimation { spring: 9; damping: 0.5 } }
    Behavior on tail { enabled: Config.v.animations; SpringAnimation { spring: 4; damping: 0.45 } }
    Item {
        visible: root.on
        anchors.centerIn: parent
        width: root.stacked ? root.dot : root.room
        height: root.stacked ? root.room : root.dot
        Repeater {
            model: Desktops.count
            Rectangle {
                required property int index
                x: root.stacked ? 0 : index * root.gap
                y: root.stacked ? index * root.gap : 0
                width: root.dot; height: root.dot; radius: root.dot / 2
                color: Config.v.dimColor
                opacity: 0.6
                MouseArea { anchors.centerIn: parent; width: root.stacked ? 24 : root.gap; height: root.stacked ? root.gap : 24; onClicked: Desktops.go(parent.index) }
            }
        }
        Rectangle {
            readonly property real from: Math.min(root.head, root.tail)
            readonly property real size: Math.abs(root.head - root.tail) + root.dot
            x: root.stacked ? 0 : from
            y: root.stacked ? from : 0
            width: root.stacked ? root.dot : size
            height: root.stacked ? size : root.dot
            radius: root.dot / 2
            color: Tint.accent
        }
    }
}
