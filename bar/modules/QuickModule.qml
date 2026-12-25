import QtQuick
import qs.core
import qs.services
import qs.ui
import qs.bar

// Opens quick settings. Scrolling changes the volume, which the tip then shows.
Target {
    id: root
    place: "quick"
    property bool heard: false
    tip: Ui.sheet === "quick" ? "" : heard && Audio.ready ? "Volume " + Math.round(Audio.volume * 100) + "%" + (Audio.muted ? ", muted" : "") : "Quick settings"
    implicitWidth: Config.v.trayIconSize + 8
    implicitHeight: Config.v.trayIconSize + 8
    Connections { target: Audio; function onVolumeChanged() { root.heard = true; quiet.restart(); } function onMutedChanged() { root.heard = true; quiet.restart(); } }
    Timer { id: quiet; interval: 1600; onTriggered: root.heard = false }
    QuickGlyph { anchors.centerIn: parent; size: Math.round(Config.v.trayIconSize * 0.84); scale: root.grow }
}
