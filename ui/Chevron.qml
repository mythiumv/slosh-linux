import QtQuick
import QtQuick.Shapes
import qs.core

// The tray arrow, drawn as a line so it stays sharp at any size
Shape {
    id: root
    property real size: 10
    width: size
    height: size
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: Config.v.textColor
        strokeWidth: Math.max(root.size * 0.15, 1.4)
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        startX: root.size * 0.1; startY: root.size * 0.7
        PathLine { x: root.size * 0.5; y: root.size * 0.3 }
        PathLine { x: root.size * 0.9; y: root.size * 0.7 }
    }
}
