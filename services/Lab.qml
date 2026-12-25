pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core
import "../core/lab.js" as L

// Audio Lab: an equalizer in front of the output, and effects and app sound on
// the microphone. Nothing runs while it is all off.
Singleton {
    id: root
    property bool there: false      // PipeWire's tools are installed
    readonly property var v: Config.v
    readonly property string problem: eq.failed || mic.failed || hear.failed ? "PipeWire could not start it. Turn it off and on to try again" : ""
    property bool hearing: false    // Plays your own microphone back to you, only while its page is open
    readonly property bool paged: Ui.settings && Ui.page === "lab"
    onPagedChanged: hearing = false

    // Equalizer
    readonly property var freqs: L.frequencies(v.eqFreqs)
    readonly property var gains: L.gains(v.eqGains, freqs)
    readonly property var own: L.saved(v.eqSaved)
    readonly property string preset: L.nameOf(gains, freqs, own)
    readonly property var eqGraph: L.eqGraph(freqs, gains, v.eqWidth, v.eqSafe, v.eqLevel)
    function setGains(list) { Config.set("eqGains", list.map(g => Math.round(Math.max(-v.eqRange, Math.min(v.eqRange, g)) * 2) / 2).join(",")); }
    function setBand(index, db) { const g = gains.slice(); g[index] = db; setGains(g); }
    function use(name) { const p = own[name] ?? L.presets[name]; if (p) Config.set("eqGains", L.fit(p, freqs).join(",")); }
    function save(name) {
        name = L.cleanName(name);
        if (name) Config.set("eqSaved", L.pack(Object.assign({}, own, { [name]: gains })));
        return name;
    }
    function forget(name) { const all = Object.assign({}, own); delete all[name]; Config.set("eqSaved", L.pack(all)); }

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
    component Child: Process {
        id: child
        property string file
        property string shape       // Empty is off
        property var make: () => ""
        property int fails: 0
        property real since: 0
        property bool failed: false
        readonly property string path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/slosh-" + file + ".conf"
        property Timer kick: Timer { interval: 200; onTriggered: { if (child.running) child.running = false; else child.begin(); } }
        onShapeChanged: { fails = 0; failed = false; kick.restart(); }
        function begin() {
            if (!shape) return;
            since = Date.now();
            // Ends with Slosh, however that ends
            command = file ? ["sh", "-c", 'umask 077; printf %s "$1" > "$2" && exec setpriv --pdeathsig TERM pipewire -c "$2"', "sh", make(), path] : make();
            running = true;
        }
        onExited: {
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
    readonly property bool any: there && (v.eqOn || micOn)
    function node(name) { return any ? Pipewire.nodes.values.find(n => n.name === name) ?? null : null; }

    Child { id: eq; file: "eq"; shape: root.there && root.v.eqOn ? L.shape(root.eqGraph) : ""; make: () => L.eqConfig(root.eqGraph) }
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
    Setter { node: root.node("slosh_eq"); params: root.v.eqOn ? L.params(root.eqGraph) : "" }
    Setter { node: root.node("slosh_fx_in"); params: root.micOn ? L.params(root.voiceGraph) : "" }
    Setter { node: root.v.shareOn ? root.node("slosh_share_in") : null; params: L.params(root.shareGraph) }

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
        case "band": { const [i, db] = value.split(" "); setBand(+i, +db); break; }
        case "use": use(value); break;
        case "save": return save(value);
        case "forget": forget(value); break;
        case "hear": hearing = value === "1"; break;
        case "app": { const [key, part] = value.split(" "), a = Audio.apps.find(a => a.key === key); if (!a) return null; if (part === "mute") Audio.muteApp(a); else Audio.setApp(a, +part); break; }
        case "mic": Audio.setMic(+value); break;
        }
        return { gains: gains, freqs: freqs, preset: preset, own: Object.keys(own), problem: problem, there: there, mic: Audio.mic, sinks: Audio.sinks.map(s => s.name),
            apps: Audio.apps.map(a => [a.key, a.name, Audio.appVolume(a), Audio.appMuted(a)]), running: [eq.running, mic.running, hear.running], pre: eqGraph.nodes[0].control.Mult };
    }
}
