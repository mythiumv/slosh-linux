import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

import Quickshell.Services.Pipewire
// Loudness of the last moments, newest in the middle or at the end
Target {
    id: root
    property var levels: []
    readonly property int bars: Config.v.vizBars
    readonly property real tall: Config.v.thickness - 20
    place: "visualizer"
    blobbed: Media.on
    implicitWidth: Media.on ? (bar.upright ? tall : bars * (Config.v.vizBarWidth + 2)) + 8 : 0
    implicitHeight: Media.on ? (bar.upright ? bars * (Config.v.vizBarWidth + 2) + 8 : tall) : 0
    PwNodePeakMonitor { id: peak; node: Pipewire.defaultAudioSink; enabled: Media.playing }
    Timer {
        interval: 45
        repeat: true
        running: Media.playing || root.levels.some(l => l > 0.01)
        onTriggered: root.levels = [Media.playing ? Math.min(peak.peak * Config.v.vizGain, 1) : 0].concat(root.levels).slice(0, root.bars)
    }
    Repeater {
        model: root.bars
        Rectangle {
            required property int index
            readonly property int back: Config.v.vizMirror ? Math.floor(Math.abs(index - (root.bars - 1) / 2)) : root.bars - 1 - index
            readonly property real size: Math.max((root.levels[back] ?? 0) * root.tall, Config.v.vizBarWidth)
            readonly property real at: 4 + index * (Config.v.vizBarWidth + 2)
            width: root.bar.upright ? size : Config.v.vizBarWidth
            height: root.bar.upright ? Config.v.vizBarWidth : size
            x: root.bar.upright ? (root.width - width) / 2 : at
            y: root.bar.upright ? at : (root.height - height) / 2
            radius: Config.v.vizBarWidth / 2
            color: Tint.accent
            visible: Media.on
        }
    }
}
