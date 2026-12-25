import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

Target {
    place: "volume"
    tip: Audio.ready ? "Volume " + Math.round(Audio.volume * 100) + "%" + (Audio.muted ? ", muted" : "") : "No sound output"
    implicitWidth: row.width + 12
    implicitHeight: row.height + 8
    Grid {
        id: row
        anchors.centerIn: parent
        columns: bar.upright ? 1 : 2
        spacing: 6
        verticalItemAlignment: Grid.AlignVCenter
        horizontalItemAlignment: Grid.AlignHCenter
        Glyph { source: Audio.icon; size: Config.v.trayIconSize; scale: parent.parent.grow }
        Txt { text: Math.round(Audio.volume * 100) + (bar.upright ? "" : "%"); visible: Config.v.volumeText && Audio.ready }
    }
}
