pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core
import "../core/lab.js" as L
import "../core/schema.js" as Schema

// Audio Lab: an equalizer in front of the output, and effects and app sound on
// the microphone. Nothing runs while it is all off.
Singleton {
    id: root
    property bool there: false      // PipeWire's tools are installed
    readonly property var v: Config.v
    readonly property string problem: everything.failed || each.instances.some(s => s.failed) || mic.failed || hear.failed ? "PipeWire could not start it. Turn it off and on to try again" : ""
    property bool hearing: false    // Plays your own microphone back to you, only while its page is open
    readonly property bool paged: Ui.settings && Ui.page === "lab"
    onPagedChanged: hearing = false

    // What you hear: one sound for everything, and one for each app that has its own
    readonly property var general: everything
    Sound { id: everything }
    Variants { id: each; model: root.known; Sound { required property var modelData; app: modelData } }
    // An app stays in here once it had one, as its filter needs a moment to hand the app back
    property var known: []
    readonly property var owners: Object.keys(Devices.sounds)
    onOwnersChanged: { const more = owners.filter(k => !known.includes(k)); if (more.length) known = known.concat(more); }
    Component.onCompleted: ownersChanged()
    readonly property bool owning: there && owners.some(k => Devices.sounds[k].on)
    function soundOf(key) { return each.instances.find(s => s.app === key) ?? null; }
    // Where the apps go that have one: app to node
    readonly property var places: { const out = {}; for (const s of each.instances) if (s.place) out[s.app] = s.place; return out; }
    function own(key, name, on) { Devices.setSound(key, Object.assign({ name: name, values: {} }, Devices.sounds[key], { on: on })); }
    property string picked          // The app shown under App sounds
    readonly property bool active: everything.active
    readonly property string preset: everything.preset
    readonly property var labs: L.savedLabs(v.labSaved)
    readonly property var presets: L.saved(v.eqSaved)
    function forgetLab(name) { const all = Object.assign({}, labs); delete all[name]; Config.set("labSaved", Object.keys(all).length ? JSON.stringify(all) : ""); }
    function forget(name) { const all = Object.assign({}, presets); delete all[name]; Config.set("eqSaved", L.pack(all)); }

    // Everything the page can do to a sound, and the filter that does it. Without an `app` it is the settings themselves.
    component Sound: Scope {
        id: sound
        property string app
        readonly property var entry: app ? Devices.sounds[app] ?? null : null
        // Of an app, all but what makes up its sound is as everywhere else
        readonly property var base: {
            if (!app) return Config.v;
            const all = Object.assign({}, Config.v);
            for (const k of L.whole) if (k !== "eqFreqs" && k !== "eqWidth") all[k] = Schema.byKey[k].def;
            return all;
        }
        readonly property var v: {
            const all = Object.assign({}, base), mine = entry?.values ?? {};
            for (const k of L.whole) if (k in mine) all[k] = Schema.check(k, mine[k]) ?? all[k];
            return all;
        }
        function assign(values) {
            if (!app) { Config.assign(values); return; }
            if (!entry) return;
            const next = {}, all = Object.assign({}, entry.values, values);
            for (const k of L.whole) { const good = k in all ? Schema.check(k, all[k]) : undefined; if (good !== undefined && good !== base[k]) next[k] = good; }
            Devices.setSound(app, Object.assign({}, entry, { values: next }));
        }
        function set(key, value) { if (app) assign({ [key]: value }); else Config.set(key, value); }
        function changed(key) { return app ? v[key] !== base[key] : Config.changed(key); }
        function reset(key) { if (app) set(key, base[key]); else Config.reset(key); }

        // Equalizer
        readonly property var freqs: L.frequencies(v.eqFreqs)
        readonly property var gains: L.gains(v.eqGains, freqs)
        readonly property string preset: L.nameOf(gains, freqs, root.presets)
        function setGains(list) { set("eqGains", list.map(g => Math.round(Math.max(-v.eqRange, Math.min(v.eqRange, g)) * 2) / 2).join(",")); }
        function setBand(index, db) { const g = gains.slice(); g[index] = db; setGains(g); }
        function use(name) { const p = root.presets[name] ?? L.presets[name]; if (p) set("eqGains", L.fit(p, freqs).join(",")); }
        function save(name) {
            name = L.cleanName(name);
            if (name) Config.set("eqSaved", L.pack(Object.assign({}, root.presets, { [name]: gains })));
            return name;
        }
        function toggleBoost(key) {
            const list = v.labBoosts.split(",").filter(k => k), on = list.includes(key), spec = Schema.byKey[key];
            const next = (on ? list.filter(k => k !== key) : list.concat([key])).join(",");
            assign({ labBoosts: next, [key]: L.held(spec, Object.assign({}, v, { labBoosts: next })) });
        }
        // The whole page under a name
        readonly property string lab: Object.keys(root.labs).find(n => L.whole.every(k => JSON.stringify(root.labs[n][k] ?? Schema.byKey[k].def) === JSON.stringify(v[k]))) ?? ""
        function saveLab(name) {
            name = L.cleanName(name);
            const all = {};
            for (const k of L.whole) if (v[k] !== Schema.byKey[k].def) all[k] = v[k];
            if (name) Config.set("labSaved", JSON.stringify(Object.assign({}, root.labs, { [name]: all })));
            return name;
        }
        function useLab(name) { const p = root.labs[name], all = {}; if (!p) return; for (const k of L.whole) all[k] = p[k] ?? Schema.byKey[k].def; assign(all); }
        function resetLab() { const all = {}; for (const k of L.whole) all[k] = app ? base[k] : Schema.byKey[k].def; assign(all); }

        // Where an app plays: its own output while that is there, or else the default one
        readonly property string output: {
            if (!app) return "";
            const own = Devices.apps[app];
            return own && Audio.sinks.some(s => s.name === own) ? own : Audio.sink?.name ?? "";
        }
        readonly property bool home: !app || output === (Audio.sink?.name ?? "")
        // All there is between the apps and the output
        property bool plain: false      // To compare: lets the sound pass by all of it
        // The headphone profile and Sound Boost belong to the default output
        readonly property var plan: L.plan(home ? v : Object.assign({}, v, { boostOn: false }), Schema.byKey, freqs, gains, home ? Headphones.profile : null, plain, (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/slosh-hall")
        readonly property bool active: app ? entry?.on ?? false : plan.active
        onActiveChanged: if (!active) plain = false
        // What is turned down to nothing leaves the filter a moment later, as taking it
        // out starts the filter over, and a slider may only be on its way past 0
        property var stay: ({})
        readonly property string parts: JSON.stringify({ any: active, pitch: plan.pitch !== 0 })
        onPartsChanged: { const now = JSON.parse(parts); for (const k in stay) now[k] = now[k] || stay[k]; stay = now; leave.restart(); }
        Timer { id: leave; interval: 4000; onTriggered: sound.stay = JSON.parse(sound.parts) }
        readonly property var graph: active || stay.any && !app ? L.outGraph(Object.assign({ stay: stay }, plan)) : null

        // The filters there are. For a moment there are two, and filter.py sends the app on to the new one.
        readonly property string prefix: app ? L.appNode(app) : ""
        readonly property var nodes: app && root.there && (active || eq.running) ? Pipewire.nodes.values.filter(n => n.name.startsWith(prefix)) : []
        readonly property string place: active ? nodes.map(n => n.name).filter(n => !n.endsWith("_out")).sort()[0] ?? "" : ""
        readonly property bool running: eq.running
        readonly property bool failed: eq.failed
        Child {
            id: eq
            file: sound.app ? sound.prefix.slice(6, -1) : "eq"
            role: sound.app ? "app" : ""
            swaps: true
            shape: root.there && sound.graph ? L.shape(sound.graph) : ""
            make: () => sound.app ? L.appConfig(sound.graph, eq.nick, sound.app, sound.entry?.name ?? sound.app, sound.output) : L.outConfig(sound.graph, eq.nick)
        }
        Setter {
            node: !eq.fits ? null : sound.app ? sound.nodes.find(n => n.nickname === eq.nick && !n.name.endsWith("_out")) ?? null : root.node("slosh_eq", eq.nick)
            params: sound.graph ? L.params(sound.graph) : ""
        }
        // The output may change while it runs
        readonly property var way: { const n = nodes.find(n => n.nickname === eq.nick && n.name.endsWith("_out")); return n && output ? ["pw-metadata", "-n", "default", String(n.id), "target.object", output, "Spa:String"] : null; }
        onWayChanged: if (way && String(way) !== told) { told = String(way); Quickshell.execDetached(way); }
        property string told
    }

    // Microphone
    readonly property bool effectOn: v.micFx !== "none"
    property string lastEffect: "robot"
    readonly property string effect: v.micFx
    onEffectChanged: if (effectOn) lastEffect = effect
    readonly property bool micOn: effectOn || v.shareOn || v.fxGain !== 100
    readonly property var voiceGraph: L.micGraph(L.steps(v), v.fxAmount / 100, v.fxGain / 100 * (v.shareOn ? v.shareVoice / 100 : 1))
    readonly property var shareGraph: L.single(v.shareLevel / 100)
    readonly property var shared: v.shareApps.split(",").map(s => s.trim()).filter((s, i, l) => s && l.indexOf(s) === i)
    function toggleEffect() { Config.set("micFx", effectOn ? "none" : lastEffect); }
    function toggleShared(key) { Config.set("shareApps", (shared.includes(key) ? shared.filter(k => k !== key) : shared.concat([key])).join(",")); }

    // A filter in a process of its own. A new `shape` starts it over, new `params` go in while it runs.
    // With `swaps`, scripts/filter.py stays and puts the new one in place of the old.
    component Child: Process {
        id: child
        property string file
        property string shape       // Empty is off
        property var make: () => ""
        property int fails: 0
        property real since: 0
        property bool failed: false
        property bool swaps: false
        property string role        // What filter.py is told it is for
        property string nick        // Of the filter that was started last, and its shape
        property string made
        // Until the new one is there, params would go to nodes of the old one that only share a name
        readonly property bool fits: made === shape
        readonly property string path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/slosh-" + file + ".conf"
        property Timer kick: Timer { interval: 200; onTriggered: { if (!child.running) child.begin(); else if (!child.shape || !child.swaps) child.running = false; else if (!child.fits) child.feed(); } }
        onShapeChanged: { fails = 0; failed = false; kick.restart(); }
        function begin() {
            if (!shape) return;
            since = Date.now();
            if (!swaps) made = shape;
            // Ends with Slosh, however that ends
            command = swaps ? ["setpriv", "--pdeathsig", "TERM", "python3", "-I", Quickshell.shellPath("scripts/filter.py"), path].concat(role ? [role] : []) : file ? ["sh", "-c", 'umask 077; printf %s "$1" > "$2" && exec setpriv --pdeathsig TERM pipewire -c "$2"', "sh", make(), path] : make();
            running = true;
        }
        function feed() { since = Date.now(); made = shape; nick = "slosh-" + since; write(JSON.stringify([nick, make()]) + "\n"); }
        stdinEnabled: swaps
        onStarted: if (swaps && shape) feed()
        onExited: {
            made = "";
            if (!shape) return;
            if (!kick.running && Date.now() - since < 1500 && ++fails >= 3) { failed = true; return; }
            kick.restart();
        }
    }
    component Setter: Process {
        id: setter
        property var node
        property string params
        property string sent: ""
        property Timer soon: Timer {
            interval: 30
            onTriggered: {
                if (!setter.node || setter.params === setter.sent) return;
                if (setter.running) { restart(); return; }
                setter.sent = setter.params;
                setter.command = ["pw-cli", "set-param", String(setter.node.id), "Props", setter.params];
                setter.running = true;
            }
        }
        onParamsChanged: if (node) soon.restart()
        // A new one may have been made from values that have changed since
        onNodeChanged: { sent = ""; if (node) soon.restart(); }
    }
    readonly property bool any: there && (active || micOn)
    function node(name, nick) { return any ? Pipewire.nodes.values.find(n => n.name === name && (!nick || n.nickname === nick)) ?? null : null; }

    Child {
        id: mic
        file: "mic"
        shape: root.there && root.micOn ? L.shape(root.voiceGraph) + (root.v.shareOn ? "+" : "") : ""
        make: () => L.micConfig(root.voiceGraph, root.v.shareOn ? root.shareGraph : null)
    }
    Child {
        id: hear
        shape: root.there && root.hearing && root.paged ? "on" : ""
        make: () => ["setpriv", "--pdeathsig", "TERM", "pw-loopback", "--capture-props", "{ node.name = slosh_hear_in }", "--playback-props", "{ node.name = slosh_hear_out }"]
    }
    Setter { node: mic.fits ? root.node("slosh_fx_in") : null; params: root.micOn ? L.params(root.voiceGraph) : "" }
    Setter { node: root.v.shareOn && mic.fits ? root.node("slosh_share_in") : null; params: L.params(root.shareGraph) }

    // Apps come and go, and so do their links
    readonly property string toShare: there && v.shareOn && node("slosh_share_in") && node("slosh_mix_in")
        ? JSON.stringify([shared, node("slosh_mix_in").id, Audio.apps.filter(a => shared.includes(a.key)).map(a => a.nodes.map(n => n.id))]) : ""
    onToShareChanged: if (toShare) linking.restart()
    Timer { id: linking; interval: 200; onTriggered: { if (linker.running) restart(); else linker.running = true; } }
    Process { id: linker; command: ["python3", "-I", Quickshell.shellPath("scripts/share.py")].concat(root.shared) }

    Process {
        running: true
        command: ["sh", "-c", "command -v pipewire pw-cli pw-dump pw-link pw-loopback setpriv python3 >/dev/null"]
        onExited: code => root.there = code === 0
    }
    // For tests
    function act(what, value) {
        switch (what) {
        case "band": { const [i, db] = value.split(" "); everything.setBand(+i, +db); break; }
        case "use": everything.use(value); break;
        case "save": return everything.save(value);
        case "forget": forget(value); break;
        case "hear": hearing = value === "1"; break;
        case "app": { const [key, part] = value.split(" "), a = Audio.apps.find(a => a.key === key); if (!a) return null; if (part === "mute") Audio.muteApp(a); else Audio.setApp(a, +part); break; }
        case "mic": Audio.setMic(+value); break;
        case "plain": everything.plain = value === "1"; break;
        case "boost": Audio.boost(value === "1"); break;
        case "volume": Audio.set(+value); break;
        case "sliderBoost": everything.toggleBoost(value); break;
        case "saveLab": return everything.saveLab(value);
        case "useLab": everything.useLab(value); break;
        case "forgetLab": forgetLab(value); break;
        case "resetLab": everything.resetLab(); break;
        case "route": { const [key, name] = value.split(" "), a = Audio.apps.find(a => a.key === key); if (a) Audio.route(a, name ?? ""); break; }
        case "choose": Audio.choose(Audio.sinks.find(s => s.name === value)); break;
        case "tab": Ui.tab = value; break;
        case "pick": picked = value; break;
        case "own": { const [key, on] = value.split(" "); own(key, key, on === "1"); break; }
        case "ownSet": { const [key, k] = value.split(" "); soundOf(key).set(k, JSON.parse(value.slice(key.length + k.length + 2))); break; }
        case "ownUse": { const [key, name] = value.split(" "); if (name) soundOf(key).useLab(name); else soundOf(key).resetLab(); break; }
        case "ownForget": Devices.setSound(value, null); break;
        case "phones": Headphones.words = value; break;
        case "phone": Headphones.pick(Headphones.found[+value]); break;
        case "import": Headphones.take(value); break;
        case "link": Headphones.link(value === "1"); break;
        }
        return { gains: everything.gains, freqs: everything.freqs, preset: preset, own: Object.keys(presets), sounds: Devices.sounds, sink: Audio.sink?.name ?? "", problem: problem, there: there, mic: Audio.mic, sinks: Audio.sinks.map(s => s.name),
            apps: Audio.apps.map(a => [a.key, a.name, Audio.appVolume(a), Audio.appMuted(a)]), playing: Audio.apps.reduce((all, a) => Object.assign(all, { [a.key]: Audio.playing(a) }), {}), running: [everything.running, mic.running, hear.running], plan: everything.plan, plain: everything.plain, labs: Object.keys(labs), lab: everything.lab, volume: Audio.volume, device: Audio.device, headphones: Headphones.look(), routes: Devices.apps };
    }
}
