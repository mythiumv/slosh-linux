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

    function step(by) {
        if (!ready) return;
        const next = volume + by * Config.v.volumeStep / 100, top = Config.v.volumeMax / 100;
        // Something else may already have set it above our limit; do not jump down
        sink.audio.volume = Math.max(0, by > 0 ? Math.max(Math.min(next, top), volume) : next);
        if (by > 0) sink.audio.muted = false;
    }
    function mute() { if (ready) sink.audio.muted = !muted; }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
}
