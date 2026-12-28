pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Windows snap where you drop them. KWin does the work (see scripts/snap.js); this tells it how.
// shortcut: KWin forgets it when it restarts by itself, until Slosh or a setting starts it again
Singleton {
    id: root
    property string problem: ""
    property string done: "off"
    readonly property var v: Config.v
    readonly property string wanted: v.snap ? JSON.stringify({ near: v.snapNear, split: v.snapSplit / 100, top: v.snapTop, corners: v.snapCorners, row: v.snapRow / 100, gap: v.snapGap, back: v.snapBack }) : "off"
    onWantedChanged: wait.restart()
    // One that is off may still have to give Plasma's own back
    Component.onCompleted: { done = ""; wait.restart(); }
    Timer {
        id: wait
        interval: 250
        onTriggered: {
            if (helper.running || root.done === root.wanted) return;
            root.done = root.wanted;
            helper.command = ["sh", Quickshell.shellPath("scripts/snap.sh"), root.v.snap ? "on" : "off", Config.dir].concat(root.v.snap ? [root.wanted] : []);
            helper.running = true;
        }
    }
    Process { id: helper; stdout: StdioCollector { onStreamFinished: root.problem = text.trim() } onExited: wait.restart() }
    function look() { return { wanted: wanted, done: done, busy: helper.running || wait.running, problem: problem }; }
}
