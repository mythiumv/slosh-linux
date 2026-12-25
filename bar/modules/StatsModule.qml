import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

Target {
    id: root
    readonly property string side: Config.v.statBars
    readonly property bool beside: side === "left" || side === "right"
    place: "stats"
    implicitWidth: grid.width + 12
    implicitHeight: grid.height + 6
    Grid {
        id: grid
        anchors.centerIn: parent
        columns: root.bar.upright ? 1 : Math.max(cells.count, 1)
        spacing: 16
        Repeater {
            id: cells
            model: Stats.list(Config.v.statPins).filter(c => Stats.graphs.includes(c))
            Item {
                id: cell
                required property string modelData
                readonly property color fill: Stats.hot(modelData) ? Config.v.warnColor : Tint.accent
                readonly property real level: Math.min(Stats.level(modelData) / 100, 1)
                readonly property real textWidth: root.bar.upright ? Config.v.thickness - 14 : ({ cpu: 74, gpu: 74, ram: 66, vram: 62, net: 82, disk: 68 })[modelData] * Config.v.fontScale
                width: textWidth + (root.beside ? 11 : 0)
                height: words.height + (root.side === "below" || root.side === "above" ? 6 : 0)
                Column {
                    id: words
                    x: root.side === "left" ? 11 : 0
                    y: root.side === "above" ? 6 : 0
                    width: cell.textWidth
                    Item {
                        width: parent.width
                        height: value.height + (root.bar.upright ? name.height : 0)
                        Txt { id: name; text: cell.modelData; dim: true; size: root.bar.upright ? 10 : 12 }
                        Txt { id: value; anchors.right: root.bar.upright ? undefined : parent.right; y: root.bar.upright ? name.height : 0; text: Stats.value(cell.modelData); size: root.bar.upright ? 11 : 12; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
                    }
                    Txt { width: parent.width; visible: Config.v.statDetail && !root.bar.upright; text: Stats.detail(cell.modelData); dim: true; size: 11; font.features: ({ tnum: 1 }) }
                }
                Rectangle {
                    visible: root.side !== "none"
                    x: root.side === "right" ? cell.width - 4 : 0
                    y: root.side === "below" ? cell.height - 3 : 0
                    width: root.beside ? 4 : cell.textWidth
                    height: root.beside ? cell.height : 3
                    radius: 2
                    color: Qt.alpha(Config.v.textColor, 0.25)
                    Rectangle {
                        id: amount
                        // Readings always wobble a little. Following every pixel of that with
                        // a spring would keep the whole bar drawing all day.
                        readonly property real long: Math.max(root.beside ? cell.height : cell.textWidth, 1)
                        readonly property real goal: Math.round(cell.level * long) / long
                        property real shown: 0
                        property bool springs: false
                        onGoalChanged: { springs = Config.v.animations && root.side !== "none" && Math.abs(goal - shown) * long > 2.5; shown = goal; }
                        Component.onCompleted: shown = goal
                        Behavior on shown { enabled: amount.springs; SpringAnimation { spring: 5; damping: 0.5; epsilon: 0.5 / amount.long } }
                        readonly property real part: Math.min(Math.max(shown, 0), 1)
                        anchors.bottom: parent.bottom
                        width: root.beside ? parent.width : parent.width * part
                        height: root.beside ? parent.height * part : parent.height
                        radius: 2
                        color: cell.fill
                    }
                }
            }
        }
    }
}
