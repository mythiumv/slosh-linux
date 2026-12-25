import QtQuick
import qs.core
import qs.services

// Bars that follow what is playing, low notes first, along any edge
Item {
    id: root
    required property var bar
    property bool wanted: true
    property int bars: 7
    property real thick: Config.v.vizBarWidth
    property real tall: 18
    property bool mirror: false         // Low notes in the middle
    readonly property real run: bars * (thick + 2) - 2
    implicitWidth: bar.upright ? tall : run
    implicitHeight: bar.upright ? run : tall
    // Nothing listens for a bar that is hidden
    readonly property bool seen: wanted && !bar.hidden
    property bool counted: false
    function count(now) { if (now !== counted) { counted = now; Bands.watchers += now ? 1 : -1; } }
    onSeenChanged: count(seen)
    Component.onCompleted: count(seen)
    Component.onDestruction: count(false)
    Repeater {
        model: root.bars
        Rectangle {
            required property int index
            readonly property int band: root.mirror ? Math.floor(Math.abs(index - (root.bars - 1) / 2)) : index
            readonly property real size: Math.max(Math.min(Bands.level(band, root.mirror ? Math.ceil(root.bars / 2) : root.bars) * Config.v.vizGain / 1.4, 1) * root.tall, root.thick)
            readonly property real at: index * (root.thick + 2)
            width: root.bar.upright ? size : root.thick
            height: root.bar.upright ? root.thick : size
            x: root.bar.upright ? (root.width - width) / 2 : at
            y: root.bar.upright ? at : (root.height - height) / 2
            radius: root.thick / 2
            color: Tint.accent
        }
    }
}
