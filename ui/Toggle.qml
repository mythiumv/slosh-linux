import QtQuick
import qs.core
import qs.services

Rectangle {
    id: root
    property bool on: false
    signal toggled(bool on)
    implicitWidth: 44; implicitHeight: 24; radius: 12
    color: on ? Tint.accent : Qt.lighter(Config.v.cardColor, 1.4)
    Behavior on color { ColorAnimation { duration: 120 } }
    // The knob is a little blob too: its edges arrive one after the other
    property real lead: on ? 23 : 3
    property real tail: on ? 41 : 21
    Behavior on lead { SpringAnimation { spring: root.on ? 4 : 9; damping: 0.4 } }
    Behavior on tail { SpringAnimation { spring: root.on ? 9 : 4; damping: 0.4 } }
    Rectangle {
        x: root.lead; y: 3; height: 18; radius: 9
        width: Math.max(root.tail - root.lead, 10)
        color: root.on && Tint.accent.hslLightness > 0.55 ? "#111111" : "#ffffff"
    }
    MouseArea { anchors.fill: parent; onClicked: root.toggled(!root.on) }
}
