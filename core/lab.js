.pragma library
// PipeWire filters for Audio Lab, run as `pipewire -c` (services/Lab.qml).
// They are WirePlumber "smart filters": it puts them between apps and whatever
// device is in use, so the default output and microphone never change.
//   eq   apps -> slosh_eq -> the output, with everything the page does to what you hear
//   app  an app with a sound of its own -> slosh_app_NAME -> the output, past slosh_eq. Not a smart one:
//        services/Audio.qml sends the app there, and services/Lab.qml says which output comes after it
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
    "Bass": [4, 7, 6, 2, 0, 0, 0, 0, 0, 0],
    "Deep bass": [9, 9, 5, 0, 0, 0, 0, 0, 0, 0],
    "Punchy bass": [0, 5, 8, 1, 0, 0, 1, 2, 0, 0],
    "Warm bass": [3, 6, 7, 5, 2, 0, 0, 0, 0, 0],
    "Less bass": [-6, -5, -4, -2, 0, 0, 0, 0, 0, 0],
    "Treble": [0, 0, 0, 0, 0, 1, 2, 4, 5, 6],
    "Vocal": [-2, -2, -1, 1, 3, 4, 4, 2, 0, -1],
    "Clear voices": [-6, -5, -3, -2, 0, 2, 5, 5, 2, 0],
    "Podcast": [-12, -7, 0, 2, 0, 2, 4, 3, -2, -6],
    "Night": [-9, -7, -4, -1, 1, 3, 3, 1, -2, -5],
    "Small speakers": [-12, -4, 6, 5, 1, 0, 1, 2, 4, 4],
    "Gaming": [-3, 0, 2, -1, -2, 1, 4, 6, 4, 1],
    "Footsteps": [-4, -3, -2, -1, 0, 2, 4, 5, 3, 0],
    "Rock": [5, 4, 2, 0, -1, -1, 1, 3, 4, 5],
    "Metal": [4, 6, 3, -2, -4, -2, 2, 5, 5, 4],
    "Pop": [-1, 1, 3, 4, 3, 0, -1, -1, 1, 2],
    "Hip-hop": [7, 8, 5, 1, 0, 0, 1, 0, 2, 3],
    "Electronic": [5, 4, 1, 0, -2, 1, 0, 1, 4, 5],
    "Jazz": [2, 3, 2, 2, -1, -1, 0, 1, 3, 3],
    "Acoustic": [2, 3, 3, 1, 1, 1, 2, 3, 3, 2],
    "Classical": [5, 4, 3, 2, -1, -1, 0, 2, 3, 4],
    "Loudness": [6, 4, 0, 0, -2, 0, -1, -4, 4, 1]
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
function band(f, center, q, db, label) {
    const rate = 48000, a = Math.pow(10, db / 40), w0 = 2 * Math.PI * Math.min(center, rate * 0.49) / rate, w = 2 * Math.PI * f / rate;
    const alpha = Math.sin(w0) / (2 * q), cos = Math.cos(w0);
    const size = (b0, b1, b2) => Math.pow(b0 + b1 * Math.cos(w) + b2 * Math.cos(2 * w), 2) + Math.pow(b1 * Math.sin(w) + b2 * Math.sin(2 * w), 2);
    if (label === "bq_lowshelf" || label === "bq_highshelf") {
        const c = label === "bq_lowshelf" ? cos : -cos, up = a + 1, down = a - 1, slope = 2 * Math.sqrt(a) * alpha;
        const sign = label === "bq_lowshelf" ? 1 : -1;
        return 10 * Math.log10(size(a * (up - down * c + slope), sign * 2 * a * (down - up * c), a * (up - down * c - slope)) / size(up + down * c + slope, sign * -2 * (down + up * c), up + down * c - slope));
    }
    return 10 * Math.log10(size(1 + alpha * a, -2 * cos, 1 - alpha * a) / size(1 + alpha / a, -2 * cos, 1 - alpha / a));
}
function bandsAt(f, bands) { return bands.reduce((sum, b) => b.gain ? sum + band(f, b.freq, b.q, b.gain, b.label) : sum, 0); }
// All that changes the tone, as bands
function toneBands(p) {
    return [{ label: "bq_lowshelf", freq: 150, q: 0.7, gain: p.bass }, { label: "bq_peaking", freq: 2600, q: 0.6, gain: p.vocals },
        { label: "bq_highshelf", freq: 5000, q: 0.7, gain: p.treble }, { label: "bq_lowshelf", freq: 120, q: 0.9, gain: p.bassBoost }];
}
function eqBands(p) { return p.freqs.map((f, i) => ({ label: "bq_peaking", freq: f, q: p.q, gain: p.gains[i] })); }
function response(f, freqs, values, q) { return values.reduce((sum, g, i) => g ? sum + band(f, freqs[i], q, g) : sum, 0); }

// A band's Q in the words of the LADSPA equalizers. shortcut: exact at 48 kHz, elsewhere the top band is a bit narrower or wider
function octaves(b) { const w = 2 * Math.PI * b.freq / 48000; return 2 / Math.LN2 * Math.sin(w) / w * Math.asinh(1 / (2 * b.q)); }
function slope(b) { const a = Math.pow(10, b.gain / 40); return 1 / (1 + (1 / (b.q * b.q) - 2) / (a + 1 / a)); }

// The sliders. What a percent means is written down here and nowhere else:
//   100% is 10 dB, 150% is 13 dB, 400% is 24 dB, and below 0 the same downwards.
function curve(percent) { return Math.sign(percent) * Math.pow(Math.abs(percent) / 100, 0.63); }
function decibels(percent) { return 10 * curve(percent); }
const most = 30;        // Strength on top of a boosted slider ends here, in dB
function cap(db) { return Math.max(-most, Math.min(most, db)); }

// A slider's limits: its own, or the wider ones while its Boost is on
function boosted(v, key) { return v.labBoosts.split(",").includes(key); }
function limits(spec, v) {
    const top = boosted(v, spec.key) ? Math.max(v[spec.key + "Limit"] ?? spec.high, spec.high) : spec.high;
    return { low: spec.low < 0 ? -top : spec.low, high: top };
}
function held(spec, v) { const l = limits(spec, v); return Math.max(l.low, Math.min(l.high, v[spec.key])); }

// Effects on what you hear. `pitch`, `reverb`, `room` and `damp` add to the sliders,
// the steps are the microphone's, with some that need two channels.
const outEffects = {
    "slowed style": { about: "Lower and dreamy, with a long echo. Live sound cannot really be slowed down, so the tempo stays", pitch: -3, reverb: 140, room: 88, damp: 45, steps: [{ shelf: 6000, db: -4 }, { low: 25 }] },
    "nightcore style": { about: "Higher and brighter. Live sound cannot really be sped up, so the tempo stays", pitch: 4, steps: [{ shelf: 5000, db: 3 }] },
    "8D": { about: "Circles around your head. Made for headphones", reverb: 200, room: 58, damp: 40, steps: [{ circle: 0.11 }] },
    "vinyl": { about: "An old record, with its crackle", steps: [{ low: 45 }, { high: 9000 }, { vinyl: 1 }] },
    "radio": { about: "A small kitchen radio", steps: [{ mono: 1 }, { low: 280 }, { low: 280 }, { high: 4200 }, { high: 4200 }, { peak: 1600, q: 1, db: 4 }, { drive: 2.2 }, { clip: 0.6 }] },
    "concert hall": { about: "From a seat in the middle of a big hall", reverb: 280, room: 92, damp: 35, steps: [{ shelf: 7000, db: -2 }] },
    "next room": { about: "The party is behind that wall", reverb: 290, room: 58, damp: 80, steps: [{ high: 420 }, { high: 700 }, { peak: 90, q: 0.8, db: 4 }] },
    "underwater": { about: "Muffled and swaying", reverb: 290, room: 62, damp: 90, steps: [{ high: 420 }, { high: 420 }, { drive: 1.6 }, { wobble: 0.7, depth: 0.3 }] }
};
function outAbout(name) { return outEffects[name]?.about ?? "Pick a mood for everything you hear"; }

// The rooms reverb is made of, by Room size and seconds. scripts/filter.py makes them: noise that fades, as in Riff, where it is 0.6 s.
const halls = [[0, 0.2], [50, 0.6], [75, 1.5], [100, 4]];
// How much of a room is in this size, equally loud all the way
function share(size, i) {
    const at = halls[i][0], next = halls[size < at ? i - 1 : i + 1]?.[0];
    return size === at ? 1 : next === undefined || Math.abs(size - at) >= Math.abs(next - at) ? 0 : Math.cos(Math.PI / 2 * (size - at) / (next - at));
}

// Everything you hear, left and right. `p` is made by plan() below.
function outGraph(p) {
    const nodes = [], links = [], tie = (from, to) => links.push({ output: from, input: to });
    let count = 0, l, r;
    const add = (name, label, control, plugin, config) => {
        const n = plugin ? { type: "ladspa", name: name, plugin: plugin, label: label } : { type: "builtin", name: name, label: label };
        if (control) n.control = control;
        if (config) n.config = config;
        nodes.push(n);
        return name;
    };
    // One on each side
    const pair = (label, control, plugin, into, out) => {
        const n = label.replace(/[^a-z]/gi, "").slice(0, 8) + count++, i = ":" + (into ?? "In"), o = ":" + (out ?? "Out");
        add(n + "l", label, control, plugin); add(n + "r", label, control, plugin);
        if (l) { tie(l, n + "l" + i); tie(r, n + "r" + i); }
        l = n + "l" + o; r = n + "r" + o;
        return n;
    };
    const stereo = (name, label, control, plugin, ins, outs) => { add(name, label, control, plugin); tie(l, name + ":" + ins[0]); tie(r, name + ":" + ins[1]); l = name + ":" + outs[0]; r = name + ":" + outs[1]; };
    const start = pair("copy");
    const sum = (more, by) => { const n = pair("mixer", { "Gain 1": 1, "Gain 2": by ?? 1 }, null, "In 1"); tie(more[0], n + "l:In 2"); tie(more[1], n + "r:In 2"); };
    // Times something else that both sides share, or that each has of its own
    const times = (...by) => { const n = pair("mult", null, null, "In 1"); by.forEach((b, i) => { tie(b[0], n + "l:In " + (i + 2)); tie(b[1], n + "r:In " + (i + 2)); }); };
    // A value that slides to its new place, as a jump is heard as a click. At `rest` it is exact.
    const glide = (name, value, rest) => {
        add(name, "linear", { Mult: 0, Add: value - rest }); add(name + "slow", "bq_lowpass", { Freq: 25, Q: 0.5 }); add(name + "now", "linear", { Mult: 1, Add: rest });
        tie(start + "l:Out", name + ":In"); tie(name + ":Out", name + "slow:In"); tie(name + "slow:Out", name + "now:In");
        return [name + "now:Out", name + "now:Out"];
    };
    // A soft ceiling, x / (1 + drive * x^n)^(1/n) for n = 2 or 4. With no drive it is x itself.
    const bend = (n, ...drive) => {
        const x = [l, r];
        times(...Array(n - 1).fill(x), ...drive); pair("linear", { Mult: 1, Add: 1 });
        for (let i = n; i > 1; i /= 2) pair("sqrt");
        pair("recip"); times(x);
    };
    for (const b of p.head) pair(b.label, { Freq: b.freq, Q: b.q, Gain: b.gain });
    // Not PipeWire's own bands: those forget the sound so far whenever they change, which pops
    for (const b of eqBands(p)) pair("singlePara", { "Gain (dB)": b.gain, "Frequency (Hz)": b.freq, "Bandwidth (octaves)": octaves(b) }, "single_para_1203", "Input", "Output");
    // Bass comes last, as a layer of its own
    const [bass, vocals, treble, bassBoost] = toneBands(p), shelf = (side, b) => ({ [side + "-shelving gain (dB)"]: b.gain, [side + "-shelving frequency (Hz)"]: b.freq, [side + "-shelving slope"]: slope(b) });
    pair("triplePara", Object.assign(shelf("High", treble), { "Band 1 gain (dB)": vocals.gain, "Band 1 frequency (Hz)": vocals.freq, "Band 1 bandwidth (octaves)": octaves(vocals) }), "triple_para_1204", "Input", "Output");
    if (p.pitch || p.stay?.pitch) {
        const cents = Math.round(p.pitch * 100), octaves = Math.trunc(cents / 1200), rest = cents - octaves * 1200, semitones = Math.trunc(rest / 100);
        stereo("pitch", "rubberband-live-pitchshifter-stereo", { Octaves: octaves, Semitones: semitones, Cents: rest - semitones * 100, "Formant Preserving": 0, "Wet-Dry Mix": 0 }, "ladspa-rubberband", ["Input L", "Input R"], ["Output L", "Output R"]);
    }
    for (const s of p.steps) {
        if (s.low) pair("bq_highpass", { Freq: s.low, Q: 0.707 });
        else if (s.high) pair("bq_lowpass", { Freq: s.high, Q: 0.707 });
        else if (s.shelf) pair("bq_highshelf", { Freq: s.shelf, Q: 0.7, Gain: s.db });
        else if (s.peak) pair("bq_peaking", { Freq: s.peak, Q: s.q, Gain: s.db });
        else if (s.drive) pair("linear", { Mult: s.drive });
        else if (s.clip) pair("clamp", { Min: -s.clip, Max: s.clip });
        else if (s.vinyl) stereo("vinyl", "vynil", { Year: 1965, RPM: 33, "Surface warping": 0.12, Crackle: 0.35, Wear: 0.25 }, "vynil_1905", ["Input L", "Input R"], ["Output L", "Output R"]);
        else if (s.mono) { const a = l, b = r, n = pair("mixer", { "Gain 1": 0.5, "Gain 2": 0.5 }, null, "In 1"); tie(b, n + "l:In 2"); tie(a, n + "r:In 2"); }
        else if (s.wobble) {
            add("sway", "sine", { Freq: s.wobble, Ampl: s.depth / 2 }); add("swayup", "linear", { Mult: 1, Add: 1 - s.depth / 2 }); tie("sway:Out", "swayup:In");
            const n = pair("mult", null, null, "In 1"); tie("swayup:Out", n + "l:In 2"); tie("swayup:Out", n + "r:In 2");
        } else if (s.circle) {
            // Each side hears some of the other, and they take turns
            const a = l, b = r, m = pair("mixer", { "Gain 1": 0.65, "Gain 2": 0.35 }, null, "In 1"); tie(b, m + "l:In 2"); tie(a, m + "r:In 2");
            add("orbit", "sine", { Freq: s.circle, Ampl: 0.42 }); add("orbitl", "linear", { Mult: 1, Add: 0.58 }); add("orbitr", "linear", { Mult: -1, Add: 0.58 }); tie("orbit:Out", "orbitl:In"); tie("orbit:Out", "orbitr:In");
            const n = pair("mult", null, null, "In 1"); tie("orbitl:Out", n + "l:In 2"); tie("orbitr:Out", n + "r:In 2");
        }
    }
    // Distortion, echo and reverb as the player Riff has them: beside the song, which stays as it is
    const song = [l, r], wet = [], x = p.distortion / 100, k = 250 * Math.max(x, 0.01);
    const layer = (name, value) => { times(glide(name, value, 0)); wet.push([l, r]); [l, r] = song; };
    // Riff bends quiet sound up to the loudness of loud sound, a shock from an app that is turned down. So `level` goes in and out of it.
    add("power", "mixer", { "Gain 1": 5, "Gain 2": 5 }); add("powerslow", "bq_lowpass", { Freq: 10, Q: 0.5 }); add("powerleast", "clamp", { Min: 1e-8, Max: 100 }); add("level", "sqrt");
    times(song); tie(l, "power:In 1"); tie(r, "power:In 2"); tie("power:Out", "powerslow:In"); tie("powerslow:Out", "powerleast:In"); tie("powerleast:Out", "level:In"); [l, r] = song;
    const level = ["level:Out", "level:Out"];
    // x * (3 + k) * 20deg / (pi + k * |x|), with some more bass on both sides of it so that the bass leads
    pair("bq_lowshelf", { Freq: 90, Q: 0.707, Gain: 6 }); const hot = [l, r];
    pair("abs"); const size = [l, r]; [l, r] = level; times(glide("dirt", Math.PI / k, 0)); sum(size); pair("recip"); times(hot, level); pair("bq_lowshelf", { Freq: 90, Q: 0.707, Gain: 6 });
    layer("dirty", 0.75 * x * Math.PI / 9 * (1 + 3 / k));
    for (const c of "lr") add("echo" + c, "delay", { "Delay (s)": 0.3, Feedback: 0.35, Feedforward: 0 }, null, { "max-delay": 1 });
    tie(l, "echol:In"); tie(r, "echor:In"); l = "echol:Out"; r = "echor:Out"; layer("echoes", p.echo / 100);
    // Room size is a mix of the two rooms next to it, as loading another one would start the filter over
    halls.forEach((hall, i) => {
        for (const c of "lr") add("hall" + i + c, "convolver", null, null, { filename: p.halls + i + ".wav", channel: c === "l" ? 0 : 1, gain: 0.005627 });
        tie(l, "hall" + i + "l:In"); tie(r, "hall" + i + "r:In"); l = "hall" + i + "l:Out"; r = "hall" + i + "r:Out"; layer("size" + i, share(p.room, i));
    });
    const rooms = wet.splice(-halls.length); [l, r] = rooms[0]; rooms.slice(1).forEach(w => sum(w)); const bright = [l, r];
    pair("bq_lowpass", { Freq: 1500, Q: 0.5 }); times(glide("soft", p.damping / 100, 0)); const soft = [l, r];
    [l, r] = bright; times(glide("hard", 1 - p.damping / 100, 1)); sum(soft); layer("wet", p.reverb / 100);
    times(glide("clean", Math.max(0, 1 - 0.4 * x), 1)); wet.forEach(w => sum(w));
    // They add up, so all of it goes down by as much as that is louder
    times(glide("trim", 1 / Math.max(1, Math.hypot(Math.max(0, 1 - 0.4 * x) + 0.7 * x, 0.45 * p.reverb / 100, 1.07 * p.echo / 100)), 1));
    times(glide("loud", p.loud, 1));
    // Bass: only what the sliders add, with a ceiling of its own. So it never pushes the song around, which makes a little room for it.
    const all = [l, r], over = g => g > 1 ? 1 - Math.pow(g, -2) : 0;
    pair("triplePara", shelf("Low", bass), "triple_para_1204", "Input", "Output"); pair("triplePara", shelf("Low", bassBoost), "triple_para_1204", "Input", "Output"); sum(all, -1);
    const added = [l, r]; const wall = glide("wall", Math.sqrt(over(p.deep) * 60), 0); bend(4, wall, wall); const deep = [l, r];
    // Small speakers cannot play it, but its overtones, and it is heard in them
    sum(added, -1); pair("bq_highpass", { Freq: 180, Q: 0.707 }); times(glide("tones", over(p.deep) * 6 * Math.min(1, 3 / p.deep), 0)); sum(deep); const more = [l, r];
    // What goes over full scale is bent, as the limiter alone would only turn it all down again.
    // The lows are bent on their own first, so that they push the rest away less.
    [l, r] = all; pair("bq_lowpass", { Freq: 150, Q: 0.5 }); const lows = [l, r];
    [l, r] = all; sum(lows, -1); const rest = [l, r];
    [l, r] = lows; bend(4, glide("floor", over(p.loud * p.lows) * 10, 0)); sum(rest);
    times(glide("space", Math.pow(Math.max(1, p.deep), -0.03), 1)); sum(more);
    bend(4, glide("roof", over(p.loud * p.lows * Math.max(1, p.deep)), 0));
    // The way around all of it, to compare. Switching takes no restart, so nothing drops out.
    times(glide("mine", p.plain ? 0 : 1, 1)); const mine = [l, r];
    l = start + "l:Out"; r = start + "r:Out"; times(glide("plain", p.plain ? 1 : 0, 0)); sum(mine);
    // Boosts may be boosts: only what would go over the top is held back, 5 ms ahead
    stereo("limit", "fastLookaheadLimiter", { "Input gain (dB)": 0, "Limit (dB)": -0.1, "Release time (s)": 0.12 }, "fast_lookahead_limiter_1913", ["Input 1", "Input 2"], ["Output 1", "Output 2"]);
    return { nodes: nodes, links: links, inputs: [start + "l:In", start + "r:In"], outputs: [l, r] };
}
// From the settings to what outGraph() needs. `spec` gives a slider's limits, `head` is a headphone profile.
function plan(v, spec, freqs, values, head, plain, files) {
    const at = key => held(spec[key], v), strength = curve(at("strength")), fx = outEffects[v.outFx] ?? { steps: [] };
    const p = {
        freqs: freqs, gains: values.map(g => v.eqOn ? cap(g * strength) : 0), q: v.eqWidth,
        head: head?.bands ?? [], loud: gain((head?.preamp ?? 0) + (v.eqOn ? v.eqLevel : 0)) * (v.boostOn ? v.boostAt / 100 : 1),
        bass: cap(decibels(at("bass")) * strength), vocals: cap(decibels(at("vocals")) * strength), treble: cap(decibels(at("treble")) * strength), bassBoost: decibels(at("bassBoost")),
        distortion: at("distortion"), pitch: Math.max(-36, Math.min(36, at("pitch") + (fx.pitch ?? 0))),
        reverb: at("reverb") + (fx.reverb ?? 0), echo: at("echo"), halls: files, room: at("reverb") > 0 ? v.room : fx.room ?? v.room, damping: at("reverb") > 0 ? v.damping : fx.damp ?? v.damping,
        steps: fx.steps, plain: plain
    };
    p.deep = gain(bandsAt(60, toneBands(p))); p.lows = gain(bandsAt(60, p.head.concat(eqBands(p))));
    p.active = v.eqOn || p.head.length > 0 || v.boostOn || v.outFx !== "none" || [p.bass, p.vocals, p.treble, p.bassBoost, p.distortion, p.pitch, p.reverb, p.echo].some(x => x !== 0);
    return p;
}
// The quantum stays put, or every app that wants a smaller one would be heard as a pop when it starts and stops
function outConfig(graph, nick) {
    return config([chain("Slosh equalizer", graph,
        { "node.name": "slosh_eq", "node.nick": nick, "media.class": "Audio/Sink", "filter.smart": true, "filter.smart.name": "slosh-eq" },
        { "node.name": "slosh_eq_out", "node.nick": nick, "node.passive": true, "node.force-quantum": 1024 })]);
}
// For one app. The stamp in its name tells a new filter from the one it takes over from.
function appNode(key) { return "slosh_app_" + String(key).replace(/[^A-Za-z0-9]/g, c => "_" + c.charCodeAt(0).toString(16)).slice(0, 80) + "."; }
function appConfig(graph, nick, key, name, output) {
    const node = appNode(key) + nick.replace(/\D/g, ""), title = "Slosh: " + name;
    return config([chain(title, graph,
        { "node.name": node, "node.nick": nick, "media.class": "Audio/Sink", "priority.session": 0 },
        // Waits for its output rather than playing on another one
        { "node.name": node + "_out", "node.nick": nick, "node.passive": true, "node.force-quantum": 1024, "node.dont-fallback": true, "node.linger": true, "target.object": output })]);
}

// Headphone profiles, as AutoEQ writes them. Returns { preamp, bands } or null.
const kinds = { PK: "bq_peaking", PEQ: "bq_peaking", LS: "bq_lowshelf", LSC: "bq_lowshelf", LSQ: "bq_lowshelf", HS: "bq_highshelf", HSC: "bq_highshelf", HSQ: "bq_highshelf" };
function profile(text) {
    text = String(text).slice(0, 100000);
    const within = (x, low, high) => Math.max(low, Math.min(high, x)), pre = /^\s*Preamp:\s*(-?[\d.]+)\s*dB/mi.exec(text), out = { preamp: pre ? within(parseFloat(pre[1]) || 0, -40, 20) : 0, bands: [] };
    const graphic = /GraphicEQ:\s*([^\n]+)/i.exec(text);
    if (graphic) {
        const points = graphic[1].split(";").map(p => p.trim().split(/\s+/).map(parseFloat)).filter(p => p.length === 2 && p.every(isFinite) && p[0] > 0).sort((a, b) => a[0] - b[0]);
        if (points.length > 1) out.bands = fitCurve(points);
    } else for (const line of text.split("\n")) {
        const m = /^\s*Filter\s*\d*:\s*ON\s+([A-Z]+)\s+Fc\s+([\d.]+)\s*Hz\s+Gain\s+(-?[\d.]+)\s*dB(?:\s+Q\s+([\d.]+))?/i.exec(line), label = m && kinds[m[1].toUpperCase()];
        if (label && out.bands.length < 32) out.bands.push({ label: label, freq: within(parseFloat(m[2]) || 1000, 10, 22000), gain: within(parseFloat(m[3]) || 0, -30, 30), q: within(parseFloat(m[4]) || 0.707, 0.1, 20) });
    }
    return out.bands.length ? out : null;
}
// Bands that together follow a curve of [Hz, dB] points. Each is moved by what is still missing at its place.
function fitCurve(points) {
    const at = f => {
        const n = points.findIndex(p => p[0] >= f);
        if (n < 0) return points[points.length - 1][1];
        if (n === 0) return points[0][1];
        const a = points[n - 1], b = points[n];
        return a[1] + (b[1] - a[1]) * Math.log(f / a[0]) / Math.log(b[0] / a[0]);
    };
    const freqs = [], q = 2.2;
    for (let i = 0; i < 24; i++) freqs.push(Math.round(20 * Math.pow(1000, i / 23)));
    const values = freqs.map(() => 0);
    for (let round = 0; round < 200; round++) { const miss = freqs.map(f => at(f) - response(f, freqs, values, q)); miss.forEach((m, i) => values[i] = Math.max(-30, Math.min(30, values[i] + m * 0.3))); }
    return freqs.map((f, i) => ({ label: "bq_peaking", freq: f, gain: Math.round(values[i] * 100) / 100, q: q }));
}
// AutoEQ's list: "- [Name](./source/rig/Name) by source on rig"
function headphones(list, words, limit) {
    const want = words.toLowerCase().split(/\s+/).filter(w => w), out = [];
    if (!want.length) return out;
    for (const line of list.split("\n")) {
        const m = /^- \[(.+)\]\(\.\/(.+)\) by (.+)$/.exec(line);
        if (!m || m[2].includes("..") || !want.every(w => m[1].toLowerCase().includes(w))) continue;
        out.push({ name: m[1], path: m[2], by: m[3].trim() });
    }
    // The closest name first
    return out.sort((a, b) => a.name.length - b.name.length || a.name.localeCompare(b.name)).slice(0, limit);
}
function fileName(name) { return String(name).replace(/[\/\x00-\x1f]/g, " ").replace(/^\.+/, "").trim().slice(0, 90); }

// Presets for the whole page: everything about what you hear, but not the headphones or the microphone
const whole = ["eqOn", "eqGains", "eqFreqs", "eqWidth", "eqLevel", "bassBoost", "bass", "vocals", "treble", "strength", "distortion", "pitch", "reverb", "echo", "room", "damping", "outFx", "labBoosts"];
function savedLabs(text) {
    try { const all = JSON.parse(text || "{}"); return all && typeof all === "object" && !Array.isArray(all) ? all : {}; } catch (e) { return {}; }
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
