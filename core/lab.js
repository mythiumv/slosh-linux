.pragma library
// PipeWire filters for Audio Lab, run as `pipewire -c` (services/Lab.qml).
// They are WirePlumber "smart filters": it puts them between apps and whatever
// device is in use, so the default output and microphone never change.
//   eq   apps -> slosh_eq -> the output
//   mic  the microphone -> slosh_fx -> slosh_mix -> apps that listen
//   share  the apps you pick -> slosh_share -> slosh_mix (linked by scripts/share.py)

// SPA-JSON
function spa(v) {
    if (Array.isArray(v)) return "[ " + v.map(spa).join(" ") + " ]";
    if (v !== null && typeof v === "object") return "{ " + Object.keys(v).map(k => (/^[\w.\-]+$/.test(k) ? k : JSON.stringify(k)) + " = " + spa(v[k])).join(" ") + " }";
    return typeof v === "string" ? JSON.stringify(v) : String(v);
}
function config(chains) {
    const c = {
        "context.properties": { "log.level": 0 },
        "context.spa-libs": { "audio.convert.*": "audioconvert/libspa-audioconvert", "support.*": "support/libspa-support" },
        "context.modules": [
            { name: "libpipewire-module-rt", flags: ["ifexists", "nofail"] },
            { name: "libpipewire-module-protocol-native" }, { name: "libpipewire-module-client-node" }, { name: "libpipewire-module-adapter" }
        ].concat(chains)
    };
    return Object.keys(c).map(k => k + " = " + spa(c[k])).join("\n") + "\n";
}
function chain(title, graph, capture, playback) {
    return { name: "libpipewire-module-filter-chain", args: {
        "node.description": title, "media.name": title, "filter.graph": graph, "audio.position": ["FL", "FR"],
        "capture.props": capture, "playback.props": playback
    } };
}
// What a running filter can take without starting over: "name:Control" and its value
function params(graph) {
    const out = [];
    for (const n of graph.nodes) for (const c in n.control ?? {}) out.push(JSON.stringify(n.name + ":" + c) + " " + n.control[c]);
    return "{ params = [ " + out.join(" ") + " ] }";
}
// Everything it cannot
function shape(graph) { return graph.nodes.map(n => n.name + "/" + n.label).join(); }

function numbers(text) { return String(text).split(",").map(s => parseFloat(s)).map(n => isFinite(n) ? n : 0); }
function gain(db) { return Math.pow(10, db / 20); }

// Equalizer

const plain = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000];
const presets = {
    "Flat": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    "Bass": [6, 5, 4, 2, 0, 0, 0, 0, 0, 0],
    "Less bass": [-6, -5, -4, -2, 0, 0, 0, 0, 0, 0],
    "Treble": [0, 0, 0, 0, 0, 1, 2, 4, 5, 6],
    "Vocal": [-2, -2, -1, 1, 3, 4, 4, 2, 0, -1],
    "Rock": [5, 4, 2, 0, -1, -1, 1, 3, 4, 5],
    "Pop": [-1, 1, 3, 4, 3, 0, -1, -1, 1, 2],
    "Electronic": [5, 4, 1, 0, -2, 1, 0, 1, 4, 5],
    "Classical": [5, 4, 3, 2, -1, -1, 0, 2, 3, 4],
    "Loudness": [6, 4, 0, 0, -2, 0, -1, -4, 4, 1],
    "Footsteps": [-4, -3, -2, -1, 0, 2, 4, 5, 3, 0]
};
function frequencies(text) {
    const f = String(text).split(",").map(s => parseFloat(s)).filter(n => isFinite(n) && n >= 10 && n <= 22000)
        .sort((a, b) => a - b).filter((n, i, l) => i === 0 || n !== l[i - 1]).slice(0, 20);
    return f.length ? f : plain;
}
function gains(text, freqs, range) {
    const g = numbers(text);
    return freqs.map((f, i) => Math.max(-24, Math.min(24, g[i] ?? 0)));
}
// A preset is made for ten bands. For others it is read off between them.
function fit(values, freqs) {
    const from = values.length === plain.length ? plain : null;
    return freqs.map((f, i) => {
        if (values.length === freqs.length && (!from || freqs.join() === plain.join())) return values[i];
        // Where on the list it falls, 0 to its last
        let at;
        if (!from) at = freqs.length < 2 ? 0 : i / (freqs.length - 1) * (values.length - 1);
        else if (f <= from[0]) at = 0;
        else if (f >= from[from.length - 1]) at = from.length - 1;
        else { const n = from.findIndex(x => x > f); at = n - 1 + Math.log(f / from[n - 1]) / Math.log(from[n] / from[n - 1]); }
        const low = Math.floor(at), high = Math.min(low + 1, values.length - 1);
        return Math.round((values[low] + (values[high] - values[low]) * (at - low)) * 2) / 2;
    });
}
function saved(text) {
    const out = {};
    for (const part of String(text).split(";")) {
        const at = part.indexOf("="), name = cleanName(part.slice(0, Math.max(at, 0)));
        if (name) out[name] = numbers(part.slice(at + 1));
    }
    return out;
}
function cleanName(name) { return String(name).replace(/[=;,\x00-\x1f]/g, "").trim().slice(0, 24); }
function pack(all) { return Object.keys(all).map(n => n + "=" + all[n].join(",")).join(";"); }
function nameOf(values, freqs, own) {
    for (const all of [own, presets]) for (const n in all) if (fit(all[n], freqs).every((g, i) => Math.abs(g - values[i]) < 0.05)) return n;
    return "";
}
// How many dB a peaking band adds at f, the way PipeWire computes it
function band(f, center, q, db) {
    const rate = 48000, a = Math.pow(10, db / 40), w0 = 2 * Math.PI * Math.min(center, rate * 0.49) / rate, w = 2 * Math.PI * f / rate;
    const alpha = Math.sin(w0) / (2 * q), c = -2 * Math.cos(w0);
    const size = (b0, b1, b2) => Math.pow(b0 + b1 * Math.cos(w) + b2 * Math.cos(2 * w), 2) + Math.pow(b1 * Math.sin(w) + b2 * Math.sin(2 * w), 2);
    return 10 * Math.log10(size(1 + alpha * a, c, 1 - alpha * a) / size(1 + alpha / a, c, 1 - alpha / a));
}
function response(f, freqs, values, q) { return values.reduce((sum, g, i) => g ? sum + band(f, freqs[i], q, g) : sum, 0); }
// Bands next to each other add up, so the loudest point can be above every single one
function peak(freqs, values, q) {
    let top = 0;
    for (let i = 0; i <= 120; i++) top = Math.max(top, response(20 * Math.pow(1000, i / 120), freqs, values, q));
    return Math.max(top, ...freqs.map(f => response(f, freqs, values, q)));
}
function eqGraph(freqs, values, q, safe, level) {
    const nodes = [{ type: "builtin", name: "pre", label: "linear", control: { Mult: gain(level - (safe ? peak(freqs, values, q) : 0)) } }], links = [];
    freqs.forEach((f, i) => {
        nodes.push({ type: "builtin", name: "eq" + i, label: "bq_peaking", control: { Freq: f, Q: q, Gain: values[i] } });
        links.push({ output: (i ? "eq" + (i - 1) : "pre") + ":Out", input: "eq" + i + ":In" });
    });
    return { nodes: nodes, links: links, inputs: ["pre:In"], outputs: ["eq" + (freqs.length - 1) + ":Out"] };
}
function eqConfig(graph) {
    return config([chain("Slosh equalizer", graph,
        { "node.name": "slosh_eq", "media.class": "Audio/Sink", "filter.smart": true, "filter.smart.name": "slosh-eq" },
        { "node.name": "slosh_eq_out", "node.passive": true })]);
}

// Microphone. Steps run in order on the voice:
//   low, high: cut below or above Hz    peak: Hz, q, db    drive: times    clip: limit
//   ring: Hz    wobble: Hz, depth 0 to 1    hum: Hz, amp

const effects = {
    "potato": { about: "A cheap headset on a bad cable",
        steps: [{ low: 450 }, { low: 450 }, { high: 2600 }, { high: 2600 }, { drive: 12 }, { clip: 0.4 }, { drive: 1.6 }, { hum: 50, amp: 0.015 }] },
    "microwave": { about: "Talking through a 1982 microwave door",
        steps: [{ low: 600 }, { low: 600 }, { high: 2000 }, { high: 2000 }, { peak: 1300, q: 6, db: 14 }, { drive: 16 }, { clip: 0.3 }, { drive: 1.8 }, { hum: 100, amp: 0.03 }] },
    "walkie-talkie": { about: "Narrow, crushed and loud",
        steps: [{ low: 500 }, { low: 500 }, { high: 2800 }, { high: 2800 }, { drive: 25 }, { clip: 0.25 }, { drive: 2.4 }] },
    "robot": { about: "Metallic, one note at a time",
        steps: [{ low: 150 }, { ring: 40 }, { peak: 1800, q: 3, db: 6 }, { drive: 1.4 }] },
    "underwater": { about: "Muffled and wobbling",
        steps: [{ high: 380 }, { high: 380 }, { drive: 2.5 }, { wobble: 5, depth: 0.35 }, { drive: 1.5 }] },
    "phone": { about: "A clean phone line from the 2000s",
        steps: [{ low: 300 }, { low: 300 }, { high: 3400 }, { high: 3400 }, { drive: 3 }, { clip: 0.8 }, { drive: 1.2 }] }
};
function about(name) { return name === "none" ? "Your voice as it is" : name === "your own" ? "Made from the settings under “Your own effect”" : effects[name]?.about ?? ""; }
function steps(v) {
    if (v.micFx !== "your own") return effects[v.micFx]?.steps ?? [];
    const s = [];
    if (v.fxLow > 0) s.push({ low: v.fxLow }, { low: v.fxLow });
    if (v.fxHigh < 20000) s.push({ high: v.fxHigh }, { high: v.fxHigh });
    if (v.fxDrive > 1) s.push({ drive: v.fxDrive });
    if (v.fxClip < 1 || v.fxDrive > 1) s.push({ clip: v.fxClip });
    if (v.fxRing > 0) s.push({ ring: v.fxRing });
    if (v.fxWobble > 0) s.push({ wobble: v.fxWobble, depth: v.fxDepth });
    if (v.fxHum > 0) s.push({ hum: v.fxHumHz, amp: v.fxHum });
    return s;
}
// `amount` of the effect over the plain voice, then `loud`
function micGraph(list, amount, loud) {
    const nodes = [], links = [];
    const add = (label, control) => { const name = "n" + nodes.length; nodes.push(control ? { type: "builtin", name: name, label: label, control: control } : { type: "builtin", name: name, label: label }); return name; };
    const link = (from, to) => links.push({ output: from + ":Out", input: to });
    const start = add("copy");
    let cur = start;
    const next = (label, control, port) => { const n = add(label, control); link(cur, n + ":" + (port ?? "In")); cur = n; return n; };
    for (const s of list) {
        if (s.low) next("bq_highpass", { Freq: s.low, Q: 0.707 });
        else if (s.high) next("bq_lowpass", { Freq: s.high, Q: 0.707 });
        else if (s.peak) next("bq_peaking", { Freq: s.peak, Q: s.q, Gain: s.db });
        else if (s.drive) next("linear", { Mult: s.drive });
        else if (s.clip) next("clamp", { Min: -s.clip, Max: s.clip });
        else if (s.ring) { const sine = add("sine", { Freq: s.ring, Ampl: 1 }); link(sine, next("mult", null, "In 1") + ":In 2"); }
        else if (s.wobble) {
            // Loudness swings between 1 - depth and 1
            const sine = add("sine", { Freq: s.wobble, Ampl: s.depth / 2 }), up = add("linear", { Mult: 1, Add: 1 - s.depth / 2 });
            link(sine, up + ":In");
            link(up, next("mult", null, "In 1") + ":In 2");
        } else if (s.hum) { const sine = add("sine", { Freq: s.hum, Ampl: s.amp }); link(sine, next("mixer", { "Gain 1": 1, "Gain 2": 1 }, "In 1") + ":In 2"); }
    }
    if (list.length) { const wet = cur, both = add("mixer", { "Gain 1": amount, "Gain 2": 1 - amount }); link(wet, both + ":In 1"); link(start, both + ":In 2"); cur = both; }
    next("linear", { Mult: loud });
    return { nodes: nodes, links: links, inputs: [start + ":In"], outputs: [cur + ":Out"] };
}
function single(mult) { return { nodes: [{ type: "builtin", name: "level", label: "linear", control: { Mult: mult } }], links: [], inputs: ["level:In"], outputs: ["level:Out"] }; }
function micConfig(voice, share) {
    const source = (name, title, more) => Object.assign({ "node.name": name, "node.description": title, "media.class": "Audio/Source", "filter.smart": true, "filter.smart.name": name.replace("_", "-") }, more);
    const chains = [chain("Slosh microphone", voice, { "node.name": "slosh_fx_in", "node.passive": true },
        source("slosh_fx", "Slosh microphone", share ? { "filter.smart.after": ["slosh-mix"] } : {}))];
    if (share) chains.push(
        chain("Slosh microphone with apps", single(1), { "node.name": "slosh_mix_in", "node.passive": true }, source("slosh_mix", "Slosh microphone with apps", {})),
        chain("Slosh shared apps", share, { "node.name": "slosh_share_in", "node.autoconnect": false }, { "node.name": "slosh_share_out", "node.autoconnect": false, "node.passive": true }));
    return config(chains);
}
