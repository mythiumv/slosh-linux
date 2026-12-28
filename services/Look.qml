pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Tells the matching desktop theme what Slosh looks like right now, in look.json
Singleton {
    id: root
    property string written: ""
    readonly property string text: {
        const values = Object.assign({}, Config.v, { accent: String(Tint.accent) });
        for (const k of ["layout", "actions", "custom", "shareApps", "pinned"]) delete values[k];
        return JSON.stringify({ version: 1, wallpaper: Tint.wallpaper, values: values });
    }
    onTextChanged: if (!wait.running) wait.start()
    Component.onCompleted: wait.start()
    Timer { id: wait; interval: 100; onTriggered: if (root.text !== root.written) { root.written = root.text; file.setText(root.text + "\n"); } }
    FileView { id: file; path: Config.dir + "/look.json"; printErrors: false; preload: false; atomicWrites: true }
}
