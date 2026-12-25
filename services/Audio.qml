pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.core

Singleton {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink?.ready && sink.audio ? true : false
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property string icon: muted || volume <= 0 ? "audio-volume-muted-symbolic"
        : volume < 0.34 ? "audio-volume-low-symbolic" : volume < 0.67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"

    // Outputs to pick from
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    function title(node) { return node.description || node.nickname || node.name; }
    function choose(node) { Pipewire.preferredDefaultAudioSink = node; }
    function set(v) { if (ready) { sink.audio.volume = Math.max(0, Math.min(v, Config.v.volumeMax / 100)); if (v > 0) sink.audio.muted = false; } }

    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micReady: source?.ready && source.audio ? true : false
    readonly property real mic: micReady ? source.audio.volume : 0
    readonly property bool micMuted: micReady ? source.audio.muted : false
    function setMic(v) { if (micReady) { source.audio.volume = Math.max(0, Math.min(v, 1)); if (v > 0) source.audio.muted = false; } }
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
}
