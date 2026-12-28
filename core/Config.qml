pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "schema.js" as Schema

// Holds every setting. `v` is always complete and valid; only the differences
// from the defaults are written to disk.
Singleton {
    id: root

    property var v: Schema.defaults()
    property string profile: ""
    property var profiles: []
    property string problem: ""
    property var past: []
    readonly property bool canUndo: past.length > 0

    readonly property string dir: Quickshell.env("SLOSH_CONFIG")
        || (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/slosh"
    readonly property string layoutText: JSON.stringify(v.layout)

    property string written: ""
    property string lastKey: ""
    property real lastTime: 0

    function replace(next, key) {
        // One drag of a slider is one undo step
        const now = Date.now();
        if (!key || key !== lastKey || now - lastTime > 1500)
            past = past.concat([v]).slice(-60);
        lastKey = key || "";
        lastTime = now;
        v = next;
        saving.restart();
    }
    function set(key, value) {
        const good = Schema.check(key, value);
        if (good === undefined || JSON.stringify(good) === JSON.stringify(v[key])) return;
        replace(Object.assign({}, v, { [key]: good }), key);
    }
    // Several at once, as one step to undo
    function assign(values) {
        const next = Object.assign({}, v);
        for (const k in values) { const good = Schema.check(k, values[k]); if (good !== undefined) next[k] = good; }
        replace(next);
    }
    function reset(key) { set(key, Schema.defaults()[key]); }
    function changed(key) { return JSON.stringify(v[key]) !== JSON.stringify(Schema.defaults()[key]); }
    function undo() {
        if (!past.length) return;
        v = past[past.length - 1];
        past = past.slice(0, -1);
        lastKey = "";
        saving.restart();
    }
    // Resets the settings a kind of preset covers, then applies the preset.
    function preset(all, name) {
        const next = Object.assign({}, v), d = Schema.defaults();
        for (const n in all) for (const k in all[n]) next[k] = d[k];
        replace(Object.assign(next, Schema.clean(all[name])));
    }
    function resetAll() { replace(Schema.defaults()); }

    function parse(text) {
        const data = JSON.parse(text);
        if (!data || typeof data !== "object" || Array.isArray(data)) throw new Error("not a settings file");
        return data;
    }
    function exportText() {
        const values = Schema.clean(v);
        for (const k of own) delete values[k];
        return JSON.stringify({ slosh: 2, values: values }, null, 2) + "\n";
    }
    readonly property var own: ["headphones", "boostOn", "boostAt", "wallDir", "wallFetch"]     // Only make sense on this computer's devices
    function importText(text) {
        try {
            const data = parse(text);
            if (!data.values) throw new Error("not a Slosh profile");
            // A shared profile must not bring commands that then run by themselves
            const values = Schema.clean(data.values);
            delete values.custom;
            delete values.actions;
            delete values.monitorApp;
            // Nor send sound to others
            for (const k of ["shareOn", "shareApps", "micFx"].concat(own)) delete values[k];
            replace(Object.assign(Schema.defaults(), values,
                { custom: v.custom, actions: v.actions, monitorApp: v.monitorApp, shareOn: v.shareOn, shareApps: v.shareApps, micFx: v.micFx, headphones: v.headphones, boostOn: v.boostOn, boostAt: v.boostAt, wallDir: v.wallDir, wallFetch: v.wallFetch }));
            problem = "";
            return true;
        } catch (e) {
            problem = "Could not import: " + e.message;
            return false;
        }
    }

    // A look as a short code. Every key of a look that is not in it is at its default.
    function lookCode() { return "slosh:" + Schema.pack(JSON.stringify(Schema.lookOf(v))); }
    // The values in a code, or null. It may have been broken into lines or have words around it.
    function readLook(text) {
        const m = /slosh:([\w+\/]+=*)/.exec(text.slice(0, 20000).replace(/\s+/g, ""));
        try { return m ? Schema.lookOf(parse(Schema.unpack(m[1]))) : null; } catch (e) { return null; }
    }
    function wear(look) {
        const next = Object.assign({}, v), d = Schema.defaults();
        for (const k of Schema.lookKeys) next[k] = d[k];
        replace(Object.assign(next, Schema.lookOf(look)));
    }

    // A script may end Slosh right after changing something
    function flush() { if (saving.running) { saving.stop(); saving.triggered(); } }
    function cleanName(name) { return name.replace(/[^\w \-]/g, "").trim().slice(0, 40); }
    function saveProfile(name) {
        name = cleanName(name);
        if (!name) return;
        profileFile.path = dir + "/profiles/" + name + ".json";
        profileFile.setText(exportText());
        profile = name;
        saving.restart();
        if (!profiles.includes(name)) profiles = profiles.concat([name]).sort();
    }
    function loadProfile(name) {
        loader.wanted = name;
        loader.command = ["cat", dir + "/profiles/" + name + ".json"];
        loader.running = true;
    }
    function deleteProfile(name) {
        Quickshell.execDetached(["rm", "--", dir + "/profiles/" + name + ".json"]);
        profiles = profiles.filter(p => p !== name);
        if (profile === name) profile = "";
    }

    function readFile(text) {
        if (text === written) return;
        try {
            const data = parse(text);
            v = Object.assign(Schema.defaults(), Schema.clean(data.values || {}));
            profile = data.profile || "";
            problem = "";
        } catch (e) {
            problem = "config.json could not be read, so nothing in it was changed: " + e.message;
            console.warn(problem);
        }
    }

    Timer {
        id: saving
        interval: 400
        onTriggered: {
            root.written = JSON.stringify({ profile: root.profile, values: Schema.clean(root.v) }, null, 2) + "\n";
            file.setText(root.written);
            root.problem = "";
        }
    }
    FileView {
        id: file
        path: root.dir + "/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readFile(text())
    }
    FileView { id: profileFile; printErrors: false; preload: false }
    Process {
        id: loader
        property string wanted
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = root.parse(text);
                    root.replace(Object.assign(Schema.defaults(), Schema.clean(data.values || {})));
                    root.profile = loader.wanted;
                    root.problem = "";
                } catch (e) { root.problem = "Could not load " + loader.wanted + ": " + e.message; }
            }
        }
    }
    Process {
        running: true
        command: ["sh", "-c", 'mkdir -p "$1/profiles" && cd "$1/profiles" && ls', "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: root.profiles = text.split("\n").filter(f => f.endsWith(".json")).map(f => f.slice(0, -5))
        }
    }
}
