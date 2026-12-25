pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// What belongs to this computer's devices: the output each app uses, and the
// headphone profile of each output. In a file of its own, so that sharing your
// settings or switching profiles never carries device names along.
Singleton {
    id: root
    property var data: ({})
    readonly property var apps: data.apps ?? {}             // App to output
    readonly property var profiles: data.profiles ?? {}     // Output to headphone profile
    function put(changes) { data = Object.assign({}, data, changes); file.setText(JSON.stringify(data, null, 2) + "\n"); }
    function changed(map, key, value) { const next = Object.assign({}, map); if (value) next[key] = value; else delete next[key]; return next; }
    function setApp(key, output) { put({ apps: changed(apps, key, output) }); }
    function setProfile(output, name) { put({ profiles: changed(profiles, output, name) }); }
    FileView {
        id: file
        path: Config.dir + "/devices.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            const plain = o => o && typeof o === "object" && !Array.isArray(o);
            try { const d = JSON.parse(text()); if (plain(d)) root.data = Object.assign(d, { apps: plain(d.apps) ? d.apps : {}, profiles: plain(d.profiles) ? d.profiles : {} }); }
            catch (e) { console.info("devices.json could not be read, starting over: " + e.message); }
        }
    }
}
