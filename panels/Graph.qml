import QtQuick
import QtQuick.Shapes
import qs.core

Item {
    id: root
    property var values: []
    property real highest: 100      // Value at the upper edge
    property color line: "white"
    readonly property var points: {
        const n = Config.v.statHistory, v = values.slice(-n), out = [];
        for (let i = 0; i < v.length; i++)
            out.push(Qt.point(width * (n - v.length + i) / Math.max(n - 1, 1), height - 1 - (height - 3) * Math.min(v[i] / Math.max(highest, 1), 1)));
        return out;
    }
    Shape {
        anchors.fill: parent
        visible: root.points.length > 1
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.alpha(root.line, Config.v.graphFill)
            PathPolyline {
                path: root.points.length > 1 ? [Qt.point(root.points[0].x, root.height)].concat(root.points, [Qt.point(root.width, root.height), Qt.point(root.points[0].x, root.height)]) : []
            }
        }
        ShapePath {
            strokeWidth: Config.v.graphLine
            strokeColor: root.line
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathPolyline { path: root.points }
        }
    }
}
