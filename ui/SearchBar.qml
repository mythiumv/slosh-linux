import QtQuick
import qs.core
import qs.services

// Deliberately not Slosh's look: a Material Design 3 search bar. Full corners,
// surface container high, leading and trailing icons, state layers, a ripple,
// and emphasized motion. Sizes shrink with the bar, as M3 density allows.
Item {
    id: root
    property bool active: false
    property real rest: 220
    property real wide: 300
    property alias input: input
    signal pressed()
    signal closed()

    // M3 color roles, filled with Slosh's colors, the baseline scheme or tones of the accent
    readonly property bool slosh: Config.v.searchColors === "slosh"
    readonly property bool dark: Qt.color(Config.v.pillColor).hslLightness < 0.5
    readonly property color seed: Tint.accent
    function tone(l, chroma) { return Qt.hsla(Math.max(seed.hslHue, 0), Math.min(seed.hslSaturation, 1) * chroma, l, 1); }
    readonly property bool own: Config.v.searchColors === "accent"
    readonly property color container: slosh ? Config.v.cardColor : own ? (dark ? tone(0.175, 0.16) : tone(0.92, 0.3)) : dark ? "#2b2930" : "#ece6f0"
    readonly property color onSurface: slosh ? Config.v.textColor : own ? (dark ? tone(0.9, 0.2) : tone(0.11, 0.2)) : dark ? "#e6e0e9" : "#1d1b20"
    readonly property color onSurfaceVariant: slosh ? Config.v.dimColor : own ? (dark ? tone(0.79, 0.14) : tone(0.29, 0.14)) : dark ? "#cac4d0" : "#49454f"
    readonly property color primary: slosh ? Tint.accent : own ? (dark ? tone(0.82, 1) : tone(0.4, 0.8)) : dark ? "#d0bcff" : "#6750a4"

    readonly property real unit: height / 56     // The full size bar is 56 dp
    implicitWidth: active ? wide : rest
    implicitHeight: 56

    Rectangle {
        id: box
        width: root.active ? root.wide : root.rest
        // M3 emphasized easing, long 1 in and medium 2 out
        Behavior on width {
            enabled: Config.v.animations
            NumberAnimation { duration: root.active ? 450 : 300; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0, 0.133, 0.06, 0.166, 0.4, 0.208, 0.82, 0.25, 1, 1, 1] }
        }
        height: parent.height
        radius: height / 2
        color: root.container

        // State layer: 8 % hovered, 10 % pressed
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.onSurface
            opacity: area.pressed ? 0.1 : area.containsMouse && !root.active ? 0.08 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }
        Item {      // Ripple, kept inside the round ends
            id: rippleBox
            anchors.fill: parent
            clip: true
            anchors.leftMargin: parent.radius * 0.3
            anchors.rightMargin: parent.radius * 0.3
            Rectangle {
                id: ripple
                property real reach: 0
                property real cx: 0
                x: cx - reach; y: rippleBox.height / 2 - reach
                width: reach * 2; height: width; radius: reach
                color: root.onSurface
                opacity: 0
            }
            ParallelAnimation {
                id: rippling
                NumberAnimation { target: ripple; property: "reach"; from: 8; to: box.width; duration: 450; easing.type: Easing.OutCubic }
                NumberAnimation { target: ripple; property: "opacity"; from: 0.1; to: 0; duration: 450 }
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.IBeamCursor
            onPressed: e => {
                ripple.cx = e.x - rippleBox.x;
                if (Config.v.animations && !root.active) rippling.restart();
                root.pressed();
            }
        }
        Glyph {
            id: lead
            x: 16 * root.unit
            anchors.verticalCenter: parent.verticalCenter
            size: Math.round(24 * Math.max(root.unit, 0.72))
            source: "search-symbolic"
            color: root.onSurface
        }
        TextInput {
            id: input
            anchors.left: lead.right; anchors.leftMargin: 16 * root.unit
            anchors.right: clear.left; anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            enabled: root.active
            clip: true
            color: root.onSurface
            selectionColor: root.primary
            selectedTextColor: root.container
            font: hint.font
            onTextEdited: Search.query = text
            cursorDelegate: Rectangle {
                width: 2
                color: root.primary
                visible: input.cursorVisible
            }
            Keys.onPressed: e => {
                e.accepted = true;
                if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) Search.move(1);
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) Search.move(-1);
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) Search.choose();
                else if (e.key === Qt.Key_Escape) { if (text) Search.query = ""; else root.closed(); }
                else e.accepted = false;
            }
        }
        Text {
            id: hint
            visible: input.text === "" && input.preeditText === ""
            anchors.fill: input
            verticalAlignment: Text.AlignVCenter
            text: Config.v.searchHint
            textFormat: Text.PlainText
            color: root.onSurfaceVariant
            elide: Text.ElideRight
            // Body large
            font.family: Qt.fontFamilies().includes("Roboto") ? "Roboto" : Config.v.font || Qt.application.font.family
            font.pixelSize: Math.round(16 * Math.max(root.unit, 0.82) * Config.v.fontScale)
            font.letterSpacing: 0.5
        }
        Item {      // Trailing icon button
            id: clear
            anchors.right: parent.right; anchors.rightMargin: 4 * root.unit
            anchors.verticalCenter: parent.verticalCenter
            width: root.active && input.text ? 40 * Math.max(root.unit, 0.7) : 0
            height: 40 * Math.max(root.unit, 0.7)
            visible: width > 0
            Rectangle { anchors.fill: parent; radius: height / 2; color: root.onSurfaceVariant; opacity: over.pressed ? 0.1 : over.containsMouse ? 0.08 : 0 }
            Glyph { anchors.centerIn: parent; source: "window-close-symbolic"; size: 16; color: root.onSurfaceVariant }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { Search.query = ""; input.forceActiveFocus(); } }
        }
    }
    Connections { target: Search; function onQueryChanged() { if (input.text !== Search.query) input.text = Search.query; } }
    onActiveChanged: if (active) input.forceActiveFocus(); else input.text = ""
}
