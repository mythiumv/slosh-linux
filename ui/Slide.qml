import QtQuick
import qs.core
import qs.services

// A slider with its value to type. With a `step` it also has a minus and a plus,
// while dragging and typing stay free of the steps.
Item {
    id: root
    property real value: 0
    property real from: 0
    property real to: 1
    property bool whole: false
    property string unit: ""
    property real step: 0
    property real neutral: from     // It fills from here
    signal moved(real value)
    implicitWidth: step ? 340 : 290; implicitHeight: 30
    function partOf(v) { return Math.min(Math.max((v - from) / (to - from), 0), 1); }
    readonly property real part: partOf(value)
    readonly property real rest: partOf(neutral) * (track.width - knob.width) + (neutral > from ? 9 : 0)
    function put(v) {
        v = Math.min(Math.max(v, from), to);
        moved(whole ? Math.round(v) : Math.round(v * 100) / 100);
    }
    // Drawn here, as an icon theme's minus may be a cross
    component Stepper: Btn {
        id: stepper
        property bool plus: false
        visible: root.step > 0
        anchors.verticalCenter: parent.verticalCenter
        width: 26; implicitHeight: 26
        onClicked: root.put(root.value + (plus ? root.step : -root.step))
        Rectangle { anchors.centerIn: parent; width: 10; height: 2; radius: 1; color: stepper.ink }
        Rectangle { visible: stepper.plus; anchors.centerIn: parent; width: 2; height: 10; radius: 1; color: stepper.ink }
    }
    Stepper { usable: root.value > root.from }
    Item {
        id: track
        x: root.step ? 32 : 0
        width: parent.width - 90 - (root.step ? 64 : 0); height: parent.height
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: Qt.lighter(Config.v.cardColor, 1.4) }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; x: Math.min(root.rest, knob.x + 9); width: Math.abs(knob.x + 9 - root.rest); height: 6; radius: 3; color: Tint.accent }
        Rectangle { visible: root.neutral > root.from; anchors.verticalCenter: parent.verticalCenter; x: root.rest - 1; width: 2; height: 12; radius: 1; color: Qt.alpha(Config.v.textColor, 0.35) }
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
    Stepper { x: track.x + track.width + 6; plus: true; usable: root.value < root.to }
    Field {
        anchors.right: parent.right
        width: 80
        value: (root.whole ? String(Math.round(root.value)) : root.step ? String(Math.round(root.value * 100) / 100) : root.value.toFixed(2)) + (root.unit ? " " + root.unit : "")
        onEdited: text => { const n = parseFloat(text.replace(",", ".")); if (isFinite(n)) root.put(n); input.text = value; }
    }
}
