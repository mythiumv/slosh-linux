import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

import Quickshell.Io
// A user's own module: the first line of a command's output, and what the
// mouse does. See Settings > Custom modules.
Target {
    id: root
    required property string name
    readonly property var spec: Config.v.custom.find(c => c.name === name) ?? null
    readonly property string command: spec?.command ?? ""
    property string words: ""
    custom: true
    blobbed: spec !== null
    tip: spec?.name ?? ""
    implicitWidth: spec ? Math.max(row.width + 12, 28) : 0
    implicitHeight: spec ? 28 : 0
    onGesture: g => { const c = spec?.[g]; if (c) { Actions.run(c); soon.restart(); } }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Glyph { visible: (root.spec?.icon ?? "") !== ""; source: root.spec?.icon ?? ""; size: Config.v.trayIconSize; scale: root.grow; anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: text !== "" && !root.bar.upright; text: root.command ? root.words : (root.spec?.icon ? "" : root.name); width: Math.min(implicitWidth, 260); anchors.verticalCenter: parent.verticalCenter }
    }
    onCommandChanged: { words = ""; run.running = false; soon.restart(); }
    Process {
        id: run
        command: ["sh", "-c", root.command]
        stdout: StdioCollector { onStreamFinished: root.words = text.split("\n")[0].slice(0, 200) }
    }
    Timer { id: soon; interval: 300; running: true; onTriggered: if (root.command) run.running = true }
    Timer { interval: Math.max(root.spec?.every ?? 10, 1) * 1000; repeat: true; running: root.command !== ""; onTriggered: run.running = true }
}
