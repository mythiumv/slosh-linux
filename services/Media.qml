pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.core

Singleton {
    id: root
    // It stays on one player until that is gone or another one starts, so pausing
    // never hands the buttons to a different player.
    property var player: null
    function preferred(p) { const want = Config.v.mediaPlayer.trim().toLowerCase(); return want !== "" && (p.identity + p.dbusName).toLowerCase().includes(want); }
    function choose(started) {
        const all = Mpris.players.values;
        const score = p => (preferred(p) ? 4 : 0) + (p.isPlaying ? 2 : 0) + (p.trackTitle ? 1 : 0);
        let best = all.length ? all.reduce((a, b) => score(b) > score(a) ? b : a) : null;
        // Between two songs the title can be gone for a moment, which is no reason to leave
        const here = player && all.includes(player), blank = here && !player.trackTitle && !player.isPlaying;
        if (!blank) { untitled.stop(); gone = false; }
        else if (!gone && !untitled.running) untitled.start();
        if (here && !(blank && gone) && preferred(player) === preferred(best))
            best = started && started !== player && !player.isPlaying && preferred(started) === preferred(player) ? started : player;
        if (player !== best) { wish = null; player = best; }
    }
    property bool gone: false
    Timer { id: untitled; interval: 1000; onTriggered: { root.gone = true; root.choose(null); } }
    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property var modelData
            target: modelData
            function onIsPlayingChanged() { root.choose(modelData.isPlaying ? modelData : null); }
            function onTrackTitleChanged() { root.choose(null); }
        }
        onObjectAdded: Qt.callLater(root.choose, null)
        onObjectRemoved: Qt.callLater(root.choose, null)
    }
    Connections { target: Config; function onVChanged() { root.choose(null); } }

    // What you asked for last, until the player has caught up. Players answer
    // late, and ignore a second press that comes before that.
    property var wish: null
    readonly property bool playing: wish ?? player?.isPlaying ?? false
    function toggle() {
        if (!player || !(playing ? player.canPause : player.canPlay || player.canTogglePlaying)) return;
        wish = !playing;
        waiting.restart();
        ask();
    }
    function ask() { if (wish) player.play(); else player.pause(); }
    function next() { if (player?.canGoNext) player.next(); }
    function previous() { if (player?.canGoPrevious) player.previous(); }
    Connections {
        target: root.player
        function onIsPlayingChanged() { if (root.wish !== null && root.wish !== root.player.isPlaying) root.ask(); }
    }
    Timer { id: waiting; interval: 1500; onTriggered: root.wish = null }

    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property bool song: title !== "" && (playing || !Config.v.mediaHidePaused)
    readonly property bool on: song && !Config.v.mediaHidden
    readonly property bool timed: on && !!player && player.positionSupported && player.lengthSupported && player.length > 0
    property real progress: 0

    function open() {
        if (!player) return;
        if (player.canRaise) player.raise();
        else { const app = DesktopEntries.heuristicLookup(player.desktopEntry || player.identity); if (app) Launch.open(app); }
    }
    Timer {
        interval: 500
        repeat: true
        triggeredOnStart: true
        running: root.timed
        onTriggered: root.progress = Math.min(Math.max(root.player.position / root.player.length, 0), 1)
    }
}
