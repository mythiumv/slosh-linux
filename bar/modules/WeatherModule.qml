import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

Target {
    place: "weather"
    blobbed: Weather.on
    tip: Weather.about
    implicitWidth: Weather.on ? row.width + 12 : 0
    implicitHeight: Weather.on ? row.height + 8 : 0
    Grid {
        id: row
        visible: Weather.on
        anchors.centerIn: parent
        columns: bar.upright ? 1 : 2
        spacing: 6
        verticalItemAlignment: Grid.AlignVCenter
        Glyph { source: Weather.icon; size: Config.v.trayIconSize + 2; scale: parent.parent.grow }
        Txt { text: Weather.temp }
    }
}
