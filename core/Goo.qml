import QtQuick

// The liquid surface behind everything, made the way the Windows version does:
// draw all shapes, blur them together, sharpen the result. `shapes` is a list
// of Qt.vector4d(centerX, centerY, halfWidth, halfHeight).
Item {
    id: root
    property var shapes: []
    property vector4d blob: Qt.vector4d(0, 0, 0, 0)
    property real goo: 6
    property real corner: 999
    property real borderWidth: 0
    property real sheen: 0
    property real glow: 0
    property bool upright: false
    property color pillA: "#202020"
    property color pillB: pillA
    property color blobColor: "#3a3a3a"
    property color borderColor: "#404040"
    property color glowColor: "#ffffff"

    component Pass: ShaderEffect {
        readonly property vector4d none: Qt.vector4d(0, 0, 0, 0)
        readonly property var shapes: root.shapes
        readonly property real count: Math.min(shapes.length, 12)
        readonly property vector4d blob: root.blob
        readonly property real sigma: root.goo
        readonly property real corner: root.corner
        readonly property size size: Qt.size(width, height)
        property point way: Qt.point(1, 0)
        readonly property vector4d s0: shapes[0] ?? none
        readonly property vector4d s1: shapes[1] ?? none
        readonly property vector4d s2: shapes[2] ?? none
        readonly property vector4d s3: shapes[3] ?? none
        readonly property vector4d s4: shapes[4] ?? none
        readonly property vector4d s5: shapes[5] ?? none
        readonly property vector4d s6: shapes[6] ?? none
        readonly property vector4d s7: shapes[7] ?? none
        readonly property vector4d s8: shapes[8] ?? none
        readonly property vector4d s9: shapes[9] ?? none
        readonly property vector4d s10: shapes[10] ?? none
        readonly property vector4d s11: shapes[11] ?? none
        // Only the last pass uses these, but all share one block
        readonly property real borderWidth: root.borderWidth
        readonly property real sheen: root.sheen
        readonly property real glow: root.glow
        readonly property real vertical: root.upright ? 1 : 0
        readonly property color pillA: root.pillA
        readonly property color pillB: root.pillB
        readonly property color blobColor: root.blobColor
        readonly property color borderColor: root.borderColor
        readonly property color glowColor: root.glowColor
        width: root.width
        height: root.height
    }
    component Held: ShaderEffectSource { hideSource: true; visible: false; width: root.width; height: root.height }

    Pass { id: mask; fragmentShader: Qt.resolvedUrl("../shaders/mask.frag.qsb") }
    Held { id: maskHeld; sourceItem: mask }
    Pass { id: across; property var source: maskHeld; fragmentShader: Qt.resolvedUrl("../shaders/blur.frag.qsb") }
    Held { id: acrossHeld; sourceItem: across }
    Pass { id: down; property var source: acrossHeld; way: Qt.point(0, 1); fragmentShader: Qt.resolvedUrl("../shaders/blur.frag.qsb") }
    Held { id: downHeld; sourceItem: down }
    Pass {
        property var source: downHeld
        fragmentShader: Qt.resolvedUrl("../shaders/goo.frag.qsb")
    }
}
