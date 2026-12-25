import QtQuick
import qs.core

// Color picker: a swatch and hex field that unfold into sliders.
Column {
    id: root
    property string value: "#ffffff"
    property bool unfolded: false
    signal picked(string value)
    width: 290
    spacing: 6
    readonly property color now: value
    // Kept apart so gray or black does not lose its hue while dragging
    property real h: 0
    property real s: 0
    property real l: 0
    property string sent: ""
    function read() {
        if (value === sent) return;
        const c = Qt.color(value);
        if (c.hslHue >= 0) h = c.hslHue;
        s = c.hslSaturation;
        l = c.hslLightness;
    }
    onValueChanged: read()
    Component.onCompleted: read()
    function send() {
        const c = Qt.hsla(h, s, l, 1), two = x => Math.round(x * 255).toString(16).padStart(2, "0");
        sent = "#" + (now.a < 1 ? two(now.a) : "") + two(c.r) + two(c.g) + two(c.b);
        picked(sent);
    }
    Row {
        anchors.right: parent.right
        spacing: 8
        Rectangle {
            width: 46; height: 30; radius: 10
            color: root.now
            border.width: 1; border.color: Qt.alpha(Config.v.textColor, 0.3)
            MouseArea { anchors.fill: parent; onClicked: root.unfolded = !root.unfolded }
        }
        Field {
            width: 104
            value: root.value
            onEdited: text => {
                text = text.trim();
                if (!text.startsWith("#")) text = "#" + text;
                if (/^#[0-9a-f]{3}$/i.test(text)) text = "#" + [...text.slice(1)].map(c => c + c).join("");
                if (/^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(text)) root.picked(text);
                input.text = root.value;
            }
        }
    }
    component Strip: Item {
        id: strip
        property real at: 0
        property alias gradient: back.gradient
        signal moved(real at)
        width: root.width; height: 18
        Rectangle { id: back; anchors.fill: parent; anchors.topMargin: 3; anchors.bottomMargin: 3; radius: 6 }
        Rectangle { x: strip.at * (parent.width - width); width: 18; height: 18; radius: 9; color: "transparent"; border.width: 3; border.color: "#ffffff"
            Rectangle { anchors.fill: parent; anchors.margins: -1; radius: 10; color: "transparent"; border.color: "#80000000" } }
        MouseArea {
            anchors.fill: parent; preventStealing: true
            function go(x) { strip.moved(Math.min(Math.max((x - 9) / (width - 18), 0), 1)); }
            onPressed: e => go(e.x)
            onPositionChanged: e => { if (pressed) go(e.x); }
        }
    }
    Strip {
        visible: root.unfolded
        at: root.h
        onMoved: at => { root.h = Math.min(at, 0.999); if (root.s < 0.05) root.s = 0.7; if (root.l < 0.05 || root.l > 0.95) root.l = 0.5; root.send(); }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#ff0000" } GradientStop { position: 0.167; color: "#ffff00" }
            GradientStop { position: 0.333; color: "#00ff00" } GradientStop { position: 0.5; color: "#00ffff" }
            GradientStop { position: 0.667; color: "#0000ff" } GradientStop { position: 0.833; color: "#ff00ff" }
            GradientStop { position: 1; color: "#ff0000" }
        }
    }
    Strip {
        visible: root.unfolded
        at: root.s
        onMoved: at => { root.s = at; root.send(); }
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.hsla(root.h, 0, root.l, 1) } GradientStop { position: 1; color: Qt.hsla(root.h, 1, root.l, 1) } }
    }
    Strip {
        visible: root.unfolded
        at: root.l
        onMoved: at => { root.l = at; root.send(); }
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#000000" } GradientStop { position: 0.5; color: Qt.hsla(root.h, root.s, 0.5, 1) } GradientStop { position: 1; color: "#ffffff" } }
    }
}
