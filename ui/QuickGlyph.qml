import QtQuick
import qs.core

// Two small switches, one on and one off
Item {
    id: root
    property real size: 16
    width: size; height: size
    readonly property real tall: Math.round(size * 0.44)
    component Switch: Rectangle {
        property bool on
        width: root.size; height: root.tall; radius: height / 2
        color: on ? Config.v.textColor : "transparent"
        border.width: 1.3; border.color: Config.v.textColor
        Rectangle {
            readonly property real edge: parent.on ? 1.6 : 2.6
            height: parent.height - 2 * edge; width: height; radius: height / 2
            y: edge; x: parent.on ? parent.width - width - edge : edge
            color: parent.on ? Config.v.pillColor : Config.v.textColor
        }
    }
    Switch { on: true }
    Switch { on: false; y: root.size - height }
}
