import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

// Hides and brings back the miniplayer. Only there while there is a song.
Target {
    id: root
    custom: true
    visible: Media.song
    blobbed: Media.song
    tip: Config.v.mediaHidden ? "Show player: " + Media.title : "Hide player"
    implicitWidth: Media.song ? Config.v.trayIconSize + 6 : 0
    implicitHeight: Media.song ? Config.v.trayIconSize + 8 : 0
    onGesture: name => {
        if (name === "left") Config.set("mediaHidden", !Config.v.mediaHidden);
        else if (name === "right") Ui.openSettings("media");
        else Actions.fire("media", name, bar, middle());
    }
    Glyph {
        anchors.centerIn: parent
        source: "emblem-music-symbolic"
        size: Math.round(Config.v.trayIconSize * 0.9)
        scale: root.grow
        opacity: Config.v.mediaHidden ? 0.45 : 1
        Behavior on opacity { enabled: Config.v.animations; NumberAnimation { duration: 180 } }
    }
}
