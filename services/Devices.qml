pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// What belongs to this computer's devices and apps: the output and the sound of its
// own each app has, and the headphone profile of each output. In a file of its own, so that sharing your
// settings or switching profiles never carries device names along.
Singleton {
    id: root
    property var data: ({})
    readonly property var apps: data.apps ?? {}             // App to output
    readonly property var profiles: data.profiles ?? {}     // Output to headphone profile
    readonly property var sounds: data.sounds ?? {}         // App to { name, on, values }, for Audio Lab
    function put(changes) { data = Object.assign({}, data, changes); saving.restart(); }
    // A slider being dragged changes it many times a second
    Timer { id: saving; interval: 400; onTriggered: file.setText(JSON.stringify(root.data, null, 2) + "\n") }
    function flush() { if (saving.running) { saving.stop(); saving.triggered(); } }
    function changed(map, key, value) { const next = Object.assign({}, map); if (value) next[key] = value; else delete next[key]; return next; }
    function setApp(key, output) { put({ apps: changed(apps, key, output) }); }
    function setSound(key, sound) { put({ sounds: changed(sounds, key, sound) }); }
    function setProfile(output, name) { put({ profiles: changed(profiles, output, name) }); }
    function tidy(all, plain) {
        const out = {};
        for (const k in all) if (plain(all[k])) out[k] = { name: String(all[k].name ?? k), on: all[k].on === true, values: plain(all[k].values) ? all[k].values : {} };
        return out;
    }
    FileView {
        id: file
        path: Config.dir + "/devices.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            const plain = o => o && typeof o === "object" && !Array.isArray(o);
            try { const d = JSON.parse(text()); if (plain(d)) root.data = Object.assign(d, { apps: plain(d.apps) ? d.apps : {}, profiles: plain(d.profiles) ? d.profiles : {},
                sounds: tidy(plain(d.sounds) ? d.sounds : {}, plain) }); }
            catch (e) { console.info("devices.json could not be read, starting over: " + e.message); }
        }
    }
}
