import QtQuick
import qs.core

// The blob in a list: rests on one row. The edge facing the way it goes leads,
// the other catches up, like on the bar.
Rectangle {
    id: root
    property real at: 0             // Top of the row it rests on
    property real size: 34
    property bool enabled: true
    // Less bouncy than on the bar, as a long list would throw it far past the row
    readonly property real damping: Math.max(1 - Config.v.bounce / 100, 0.78)
    readonly property Springy upper: Springy { damping: root.damping; enabled: Config.v.animations && root.enabled }
    readonly property Springy lower: Springy { damping: root.damping; enabled: Config.v.animations && root.enabled }
    function go() {
        const down = at > upper.to;
        upper.period = down ? 62 : 40;
        lower.period = down ? 40 : 62;
        upper.to = at;
        lower.to = at + size;
    }
    onAtChanged: go()
    onSizeChanged: go()
    Component.onCompleted: { go(); upper.start(at); lower.start(at + size); }
    y: Math.min(upper.value, lower.value - 20)
    height: Math.max(lower.value - upper.value, 20)
    color: Config.v.cardColor
}
