import QtQuick
import qs.core
import qs.services
import qs.bar

// The large visualizer, for a place of its own under Layout
Target {
    id: root
    place: "visualizer"
    blobbed: Bands.on
    implicitWidth: Bands.on ? spectrum.implicitWidth + 8 : 0
    implicitHeight: Bands.on ? spectrum.implicitHeight + (bar.upright ? 8 : 0) : 0
    Spectrum { id: spectrum; anchors.centerIn: parent; bar: root.bar; bars: Config.v.vizBars; tall: Config.v.thickness - 20; mirror: Config.v.vizMirror; visible: Bands.on }
}
