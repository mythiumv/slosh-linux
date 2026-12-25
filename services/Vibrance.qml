pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Digital vibrance on NVIDIA cards. The driver forgets it when the PC restarts
// or a screen reconnects, so this looks after it.
Singleton {
    id: root
    readonly property bool pretend: Quickshell.env("SLOSH_TEST") === "1"     // Tests must not touch the real screen
    property bool ok: pretend
    property string why: ""
    readonly property int percent: Config.v.vibrance
    // As on Windows, 50 % is the normal picture
    readonly property int level: Math.round((percent - 50) / 50 * (percent < 50 ? 1024 : 1023))
    property bool again: false
    function apply(keep) {
        if (pretend) return;
        if (helper.running) { again = true; return; }
        helper.command = ["python3", "-I", Quickshell.shellPath("scripts/vibrance.py")].concat(keep ? ["keep", level] : [level]);
        helper.running = true;
    }
    onLevelChanged: apply(false)
    Component.onCompleted: {
        // At 50 % it only looks whether this works, so other tools keep their value
        if (level !== 0) apply(false);
        else if (!pretend) { helper.command = ["python3", "-I", Quickshell.shellPath("scripts/vibrance.py")]; helper.running = true; }
    }
    Connections { target: Quickshell; function onScreensChanged() { if (root.level !== 0) settle.restart(); } }
    Timer { id: settle; interval: 1500; onTriggered: root.apply(false) }
    Timer { interval: 30000; repeat: true; running: root.ok && root.level !== 0 && !root.pretend; onTriggered: root.apply(true) }
    Process {
        id: helper
        stdout: StdioCollector {
            onStreamFinished: {
                try { const r = JSON.parse(text); root.ok = r.ok; root.why = r.why ?? ""; } catch (e) { root.ok = false; root.why = "Could not ask the driver"; }
            }
        }
        onExited: if (root.again) { root.again = false; Qt.callLater(root.apply, false); }
    }
}
