pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.core

Singleton {
    id: root
    readonly property var player: {
        const all = Mpris.players.values, want = Config.v.mediaPlayer.toLowerCase();
        const score = p => (want && (p.identity + p.dbusName).toLowerCase().includes(want) ? 4 : 0)
            + (p.isPlaying ? 2 : 0) + (p.trackTitle ? 1 : 0);
        return all.length ? all.reduce((a, b) => score(b) > score(a) ? b : a) : null;
    }
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property bool song: title !== "" && (playing || !Config.v.mediaHidePaused)
    readonly property bool on: song && !Config.v.mediaHidden
    readonly property bool timed: on && player.positionSupported && player.lengthSupported && player.length > 0
    property real progress: 0

    function open() {
        if (!player) return;
        if (player.canRaise) player.raise();
        else DesktopEntries.heuristicLookup(player.desktopEntry || player.identity)?.execute();
    }
    Timer {
        interval: 500
        repeat: true
        triggeredOnStart: true
        running: root.timed
        onTriggered: root.progress = Math.min(Math.max(root.player.position / root.player.length, 0), 1)
    }
}
