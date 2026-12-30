pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.core

Singleton {
    id: root
    // With no device left, a filter would be all there is
    readonly property var sink: Pipewire.defaultAudioSink?.name.startsWith("slosh_") ? null : Pipewire.defaultAudioSink
    readonly property bool ready: sink?.ready && sink.audio ? true : false
    readonly property real device: ready ? sink.audio.volume : 0
    // Above 100% with Sound Boost, Audio Lab makes it louder in front of its limiter and the device stays at 100%
    readonly property bool boosting: Config.v.boostOn && Lab.there
    readonly property real volume: boosting && Config.v.boostAt > 100 ? Config.v.boostAt / 100 : device
    readonly property real top: boosting ? 4 : Config.v.volumeMax / 100
    // Turned down by something else, such as Plasma. It must never come back louder than it looks.
    onDeviceChanged: if (boosting && ready && device < 0.995 && Config.v.boostAt > 100) Config.set("boostAt", 100)
    function boost(on) {
        // A device above 100% makes it louder by the cube, the boost by as much as it says
        const over = on && device > 1 ? Math.min(400, Math.pow(device, 3) * 100) : 100;
        Config.assign({ boostOn: on, boostAt: over });
        if (over > 100) sink.audio.volume = 1;
    }
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property string icon: muted || volume <= 0 ? "audio-volume-muted-symbolic"
        : volume < 0.34 ? "audio-volume-low-symbolic" : volume < 0.67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"

    // Outputs to pick from
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio && !n.name.startsWith("slosh_"))
    function title(node) { return node.description || node.nickname || node.name; }
    // Apps come along, also those that were sent elsewhere by themselves or by Plasma
    function choose(node) { Pipewire.preferredDefaultAudioSink = node; pulling = true; pull.restart(); }
    property bool pulling: false
    // What they are is only known a moment after `watching` starts
    Timer { id: pull; interval: 400; onTriggered: { for (const a of root.apps) if (!root.goal(a.key)) root.follow(a); root.pulling = false; } }
    // Filters and loopbacks have a link group, and play where they were told to
    function follow(app) { for (const n of app.nodes) if (!n.properties["node.link-group"]) send(n.id, ""); }
    function set(v) {
        if (!ready) return;
        v = Math.max(0, Math.min(v, top));
        sink.audio.volume = boosting ? Math.min(v, 1) : v;
        if (boosting) Config.set("boostAt", Math.max(100, Math.round(v * 1000) / 10));
        if (v > 0) sink.audio.muted = false;
    }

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
        const next = volume + by * Config.v.volumeStep / 100;
        if (boosting) { set(next); return; }
        // Something else may already have set it above our limit; do not jump down
        sink.audio.volume = Math.max(0, by > 0 ? Math.max(Math.min(next, top), volume) : next);
        if (by > 0) sink.audio.muted = false;
    }
    function mute() { if (ready) sink.audio.muted = !muted; }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

    // Apps that play something. What they are is only known while someone wants to.
    readonly property bool watching: pulling || Ui.sheet === "quick" && Config.v.quickMixer || Ui.settings && Ui.page === "lab" || Config.v.shareOn || Object.keys(Devices.apps).length > 0 || Lab.owning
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
    // An output of its own for an app, by the device's name, or "" for the default one.
    // PipeWire falls back to the default while the device is gone, and returns by itself.
    function route(app, name) { Devices.setApp(app.key, name); place(); if (!goal(app.key)) follow(app); }
    // With a sound of its own it goes to its filter, which then plays on that output
    function goal(key) { return Lab.places[key] || Devices.apps[key] || ""; }
    readonly property string places: JSON.stringify(Lab.places)
    onPlacesChanged: place()
    function send(id, name) {
        sent[id] = name;
        // -1 is the default output, even for an app that asked for another one. Without an entry it would go back there.
        Quickshell.execDetached(["pw-metadata", "-n", "default", "--", String(id), "target.object", name || "-1", name ? "Spa:String" : "Spa:Id"]);
    }
    property var sent: ({})         // By the stream's id, as apps open new ones all the time
    onAppsChanged: place()
    function place() {
        const live = {};
        for (const a of apps) for (const n of a.nodes) {
            const name = goal(a.key);
            if ((sent[n.id] ?? "") !== name) send(n.id, name);
            live[n.id] = sent[n.id];
        }
        sent = live;
    }
    // The output an app is on: the one picked here, or the one it went to without us. "" is the default one.
    function playing(app) {
        if (Devices.apps[app.key]) return Devices.apps[app.key];
        const ids = app.nodes.map(n => n?.id), on = Pipewire.linkGroups.values.filter(l => ids.includes(l.source?.id)).map(l => l.target?.name);
        return on.find(name => name !== sink?.name && sinks.some(s => s.name === name)) ?? "";
    }
    function outputName(name) { const s = sinks.find(s => s.name === name); return s ? title(s) : name; }
    function routeNote(name, own, elsewhere) {
        if (elsewhere) return "Chosen outside of Slosh. Default output brings it back";
        if (own && (!name || sinks.some(s => s.name === name))) return "With a sound of its own";
        if (!name) return Lab.active ? "With effects" : "";
        return sinks.some(s => s.name === name) ? Lab.active ? "Without effects" : "" : "Not connected. Plays on the default output until it is back";
    }
    function appVolume(app) { return app.nodes.reduce((most, n) => Math.max(most, n?.audio?.volume ?? 0), 0); }
    function appMuted(app) { return app.nodes.every(n => n?.audio?.muted ?? false); }
    function setApp(app, v) { for (const n of app.nodes) if (n?.audio) { n.audio.volume = Math.max(0, Math.min(v, Config.v.volumeMax / 100)); if (v > 0) n.audio.muted = false; } }
    function muteApp(app) { const off = !appMuted(app); for (const n of app.nodes) if (n?.audio) n.audio.muted = off; }
}
