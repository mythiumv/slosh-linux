pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.core

Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink?.ready && sink.audio ? true : false
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property string icon: muted || volume <= 0 ? "audio-volume-muted-symbolic"
        : volume < 0.34 ? "audio-volume-low-symbolic" : volume < 0.67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"

    // Outputs to pick from
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio && !n.name.startsWith("slosh_"))
    function title(node) { return node.description || node.nickname || node.name; }
    function choose(node) { Pipewire.preferredDefaultAudioSink = node; }
    function set(v) { if (ready) { sink.audio.volume = Math.max(0, Math.min(v, Config.v.volumeMax / 100)); if (v > 0) sink.audio.muted = false; } }

    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micReady: source?.ready && source.audio ? true : false
    readonly property real mic: micReady ? source.audio.volume : 0
    readonly property bool micMuted: micReady ? source.audio.muted : false
    readonly property real micTop: Config.v.micMax / 100
    onMicTopChanged: if (mic > micTop + 0.001) setMic(micTop)
    function setMic(v) {
        if (!micReady) return;
        v = Math.max(0, Math.min(v, micTop));
        // The lock goes along with what you do yourself
        if (locked) Config.set("micLockAt", Math.round(v * 100));
        source.audio.volume = v;
        if (v > 0) source.audio.muted = false;
    }
    // Apps like to turn the microphone up and down. Locked, it is put back, but not
    // more often than this, or two that disagree would keep each other busy.
    readonly property bool locked: Config.v.micLock
    property bool up: false
    Component.onCompleted: up = true
    // Later, as the setting that turned it on is still being written
    onLockedChanged: Qt.callLater(keepLevel)
    function keepLevel() { if (up && locked && micReady) Config.set("micLockAt", Math.round(mic * 100)); }
    readonly property bool strayed: locked && micReady && Math.abs(mic - Config.v.micLockAt / 100) > 0.006
    onStrayedChanged: if (strayed) back.start()
    Timer { id: back; interval: 150; onTriggered: { if (!root.strayed) return; root.source.audio.volume = Math.min(Config.v.micLockAt / 100, root.micTop); again.start(); } }
    Timer { id: again; interval: 1000; onTriggered: if (root.strayed) back.start() }
    function muteMic() { if (micReady) source.audio.muted = !micMuted; }

    function step(by) {
        if (!ready) return;
        const next = volume + by * Config.v.volumeStep / 100, top = Config.v.volumeMax / 100;
        // Something else may already have set it above our limit; do not jump down
        sink.audio.volume = Math.max(0, by > 0 ? Math.max(Math.min(next, top), volume) : next);
        if (by > 0) sink.audio.muted = false;
    }
    function mute() { if (ready) sink.audio.muted = !muted; }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

    // Apps that play something. What they are is only known while someone wants to.
    readonly property bool watching: Ui.sheet === "quick" && Config.v.quickMixer || Ui.settings && Ui.page === "lab" || Config.v.shareOn
    readonly property var streams: watching ? Pipewire.nodes.values.filter(n => n.isStream && !n.name.startsWith("slosh_")) : []
    PwObjectTracker { objects: root.streams }
    // One entry for each app, as a browser has a stream for every tab
    readonly property var apps: {
        const all = {};
        for (const n of streams) {
            const p = n.ready && n.audio ? n.properties : null;
            if (p?.["media.class"] !== "Stream/Output/Audio") continue;
            const key = p["application.process.binary"] || p["application.name"] || n.name;
            if (["quickshell", "qs", "pw-loopback"].includes(key)) continue;
            if (!all[key]) all[key] = { key: key, name: appName(p, key), icon: appEntry(p)?.icon || "audio-x-generic", nodes: [] };
            all[key].nodes.push(n);
        }
        return Object.values(all).sort((a, b) => a.name.localeCompare(b.name));
    }
    function appEntry(p) {
        for (const id of [p["application.id"], p["pipewire.access.portal.app_id"], p["application.process.binary"], p["application.name"]]) {
            const e = id ? DesktopEntries.heuristicLookup(id) : null;
            if (e) return e;
        }
        return null;
    }
    function appName(p, key) {
        const name = appEntry(p)?.name || (p["application.name"] ?? "").replace(/^ALSA plug-in \[(.+)\]$/, "$1") || key;
        return name.charAt(0).toUpperCase() + name.slice(1);
    }
    function appVolume(app) { return app.nodes.reduce((most, n) => Math.max(most, n?.audio?.volume ?? 0), 0); }
    function appMuted(app) { return app.nodes.every(n => n?.audio?.muted ?? false); }
    function setApp(app, v) { for (const n of app.nodes) if (n?.audio) { n.audio.volume = Math.max(0, Math.min(v, Config.v.volumeMax / 100)); if (v > 0) n.audio.muted = false; } }
    function muteApp(app) { const off = !appMuted(app); for (const n of app.nodes) if (n?.audio) n.audio.muted = off; }
}
