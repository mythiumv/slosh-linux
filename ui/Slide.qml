import QtQuick
import qs.core
import qs.services

Item {
    id: root
    property real value: 0
    property real from: 0
    property real to: 1
    property bool whole: false
    property string unit: ""
    signal moved(real value)
    implicitWidth: 290; implicitHeight: 30
    readonly property real part: Math.min(Math.max((value - from) / (to - from), 0), 1)
    function put(v) {
        v = Math.min(Math.max(v, from), to);
        moved(whole ? Math.round(v) : Math.round(v * 100) / 100);
    }
    Item {
        id: track
        width: parent.width - 90; height: parent.height
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: Qt.lighter(Config.v.cardColor, 1.4) }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: knob.x + 9; height: 6; radius: 3; color: Tint.accent }
        Rectangle {
            id: knob
            x: root.part * (track.width - width)
            anchors.verticalCenter: parent.verticalCenter
            width: 18; height: 18; radius: 9
            color: Tint.accent
            border.width: 3; border.color: Config.v.panelColor
            scale: area.pressed ? 1.2 : 1
        }
        MouseArea {
            id: area
            anchors.fill: parent
            preventStealing: true
            function at(x) { root.put(root.from + (x - 9) / (width - 18) * (root.to - root.from)); }
            onPressed: e => at(e.x)
            onPositionChanged: e => { if (pressed) at(e.x); }
        }
    }
    Field {
        anchors.right: parent.right
        width: 80
        value: (root.whole ? String(Math.round(root.value)) : root.value.toFixed(2)) + (root.unit ? " " + root.unit : "")
        onEdited: text => { const n = parseFloat(text.replace(",", ".")); if (isFinite(n)) root.put(n); input.text = value; }
    }
}
