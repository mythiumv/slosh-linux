pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Notices when volume or brightness change, for the popup that shows it
Singleton {
    id: root
    readonly property bool on: Config.v.levels
    property var now: null          // { name, icon, value from 0 to 1, text, off }
    property int serial: 0
    // Not for what you see changing anyway, nor for what a new device brings along
    readonly property bool quiet: !on || Ui.sheet === "quick" || Ui.settings || settling.running
    function show(name, icon, value, text, off) {
        if (quiet) return;
        next = { name: name, icon: icon, value: Math.max(0, Math.min(value, 1)), text: text, off: off };
        if (!hold.running) hold.start();
    }
    // A device that goes reads as 0% just before it is known to have changed
    property var next: null
    Timer { id: hold; interval: 40; onTriggered: if (!root.quiet) { root.now = root.next; root.serial++; } }
    function volume() { show("volume", Audio.icon, Audio.volume / Audio.top, Audio.muted ? "Muted" : Quick.percent(Audio.volume), Audio.muted); }
    Timer { id: settling; interval: 1500; running: true }
    onOnChanged: if (on) settling.restart()
    Connections {
        target: Audio
        function onSinkChanged() { settling.restart(); }
        function onReadyChanged() { settling.restart(); }
        function onSourceChanged() { settling.restart(); }
        function onMicReadyChanged() { settling.restart(); }
        function onVolumeChanged() { root.volume(); }
        function onMutedChanged() { root.volume(); }
        function onMicMutedChanged() { root.show("microphone", Audio.micMuted ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic", Audio.mic / Audio.micTop, Audio.micMuted ? "Muted" : Quick.percent(Audio.mic), Audio.micMuted); }
    }
    Process {
        id: ear
        running: root.on
        command: ["gdbus", "monitor", "--session", "--dest", "org.kde.ScreenBrightness", "--object-path", "/org/kde/ScreenBrightness"]
        stdout: SplitParser {
            onRead: line => {
                const m = /BrightnessChanged \('(\w+)', (\d+),/.exec(line), s = m ? Quick.screens.find(s => s.path.endsWith("/" + m[1])) : null;
                if (s) root.show("brightness", "high-brightness-symbolic", m[2] / s.max, Quick.percent(m[2] / s.max), false);
            }
        }
        onExited: if (root.on) again.restart()
    }
    Timer { id: again; interval: 3000; onTriggered: ear.running = root.on }

    // Plasma's own makes way, and comes back
    property string done: ""
    readonly property string wanted: on ? "on" : "off"
    onWantedChanged: apply()
    Component.onCompleted: apply()
    function apply() {
        if (helper.running || done === wanted) return;
        done = wanted;
        helper.command = ["sh", Quickshell.shellPath("scripts/levels.sh"), done, Config.dir];
        helper.running = true;
    }
    Process { id: helper; onExited: Qt.callLater(root.apply) }
}
