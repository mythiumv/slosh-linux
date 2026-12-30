"""Audio Lab on a sound server of its own, where nothing can be heard. Only through nested.sh:
tests/nested.sh 1 "python3 $PWD/tests/lab.py eq|tone|presets|boost|most|pitch|distort|beside|moods|phones|apps|follow|each|viz|slider|voice|own|share|page|bands|steady"
"""
import array, json, math, os, random, re, signal, struct, subprocess, sys, time, wave
HERE = os.path.dirname(os.path.abspath(__file__)); R = os.environ["XDG_RUNTIME_DIR"]
if "slosh-nested" not in R: sys.exit("Run this through nested.sh, or it would touch your own sound.")
os.environ.update(PIPEWIRE_RUNTIME_DIR=R, PIPEWIRE_REMOTE="pipewire-0", PULSE_RUNTIME_PATH=R + "/pulse", XDG_STATE_HOME=R + "/state"); os.environ.pop("PULSE_SERVER", None)
def sh(*a): return subprocess.run(a, capture_output=True, text=True).stdout
def bg(*a, **k): return subprocess.Popen(a, stdout=subprocess.DEVNULL, stderr=k.pop("err", subprocess.DEVNULL), **k)
server = [bg("pipewire")]; time.sleep(.6); server.append(bg("wireplumber", "-p", "policy")); time.sleep(1)
def device(n, cls, rank): sh("pw-cli", "create-node", "adapter", "{ factory.name=support.null-audio-sink node.name=%s node.description=%s media.class=%s object.linger=true audio.position=[FL FR] priority.session=%d monitor.channel-volumes=true }" % (n, n, cls, rank))
device("real_a", "Audio/Sink", 1000); device("real_b", "Audio/Sink", 900)
# A microphone that hears what is linked into it
server.append(bg("pw-loopback", "--capture-props", "{ node.name=mic_feed node.autoconnect=false }", "--playback-props", "{ node.name=real_mic node.description=real_mic media.class=Audio/Source priority.session=1900 }")); time.sleep(.6)
BANDS = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
def tones(name, list, loud, seconds=60):
    # A second that repeats, as every tone is a whole number of hertz
    one = b"".join(struct.pack("<hh", *[round(sum(loud * math.sin(2 * math.pi * hz * i / 48000 + k) for k, hz in enumerate(list)))] * 2) for i in range(48000))
    with wave.open(f"{R}/{name}.wav", "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000); w.writeframes(one * seconds)
def levels(list, target=None, sink=False):
    f = R + "/r.wav"; p = bg("pw-record", "-P", "{ node.name=recorder%s }" % (" node.autoconnect=false" if sink else ""), f); time.sleep(.4)
    # By hand, or it would be given what goes into the equalizer
    if sink: [sh("pw-link", f"{target}:monitor_{c}", f"recorder:input_{c}") for c in ("FL", "FR")]
    time.sleep(1.6); p.send_signal(signal.SIGINT); p.wait()
    with wave.open(f) as w: n, c = w.getnframes(), w.getnchannels(); d = struct.unpack("<%dh" % (n * c), w.readframes(n))[::c][-48000:]
    out = {}
    for hz in list:         # Goertzel
        k = 2 * math.cos(2 * math.pi * hz / 48000); a = b = 0
        for x in d: a, b = x + k * a - b, a
        out[hz] = 2 * math.sqrt(max(a * a + b * b - k * a * b, 0)) / max(len(d), 1)
    return out
def record(target="real_a", seconds=1.0, settle=.5):
    """Both channels as they leave, unclipped"""
    f = R + "/r.raw"; p = bg("pw-record", "--raw", "--format", "f32", "--rate", "48000", "--channels", "2", "-P", "{ node.name=recorder node.autoconnect=false }", f); time.sleep(.4)
    [sh("pw-link", f"{target}:monitor_{c}", f"recorder:input_{c}") for c in ("FL", "FR")]
    time.sleep(seconds + settle); p.send_signal(signal.SIGINT); p.wait(); d = array.array("f", open(f, "rb").read()[:os.path.getsize(f) // 8 * 8]); n = int(48000 * seconds) * 2; return d[-n:][::2], d[-n:][1::2]
def size(x, hz):
    k = 2 * math.cos(2 * math.pi * hz / 48000); a = b = 0
    for v in x: a, b = v + k * a - b, a
    return 2 * math.sqrt(max(a * a + b * b - k * a * b, 0)) / max(len(x), 1)
def rms(x): return math.sqrt(sum(v * v for v in x) / max(len(x), 1))
def db(a, b): return round(20 * math.log10(max(a, .01) / max(b, .01)), 2)
def music(name, seconds=60):
    """Loud and dense, as records are: a kick, a bass, a chord and hats, almost at full scale"""
    dice = random.Random(1); one = []
    for i in range(48000):
        t = i / 48000; k = t % .5; h = t % .25
        x = .75 * math.exp(-9 * k) * math.sin(2 * math.pi * 55 * k) + .3 * math.sin(2 * math.pi * 55 * t) + .1 * math.sin(2 * math.pi * 110 * t) + .17 * sum(math.sin(2 * math.pi * hz * t + hz) * 220 / hz for hz in (220, 277, 330, 440, 554, 880, 1320, 2640)) + .12 * math.exp(-40 * h) * dice.uniform(-1, 1)
        one.append(round(31000 * math.tanh(1.25 * x)))
    with wave.open(f"{R}/{name}.wav", "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000); w.writeframes(b"".join(struct.pack("<hh", v, v) for v in one) * seconds)
def below(x, hz, times=4):
    for _ in range(times):
        y = 0; a = 1 - math.exp(-2 * math.pi * hz / 48000); out = []
        for v in x: y += a * (v - y); out.append(y)
        x = out
    return x
def parts(x):
    """Loudness of all, the lows and the mids, in dB"""
    m = below(x, 3000)
    for _ in range(2): m = [a - b for a, b in zip(m, below(m, 400, 1))]
    return [20 * math.log10(max(rms(v), 1e-6)) for v in (x, below(x, 200), m)]
def graph():
    d = json.loads(sh("pw-dump")); n = {o["id"]: o["info"]["props"].get("node.name") for o in d if o["type"].endswith(":Node")}
    return sorted({(n.get(o["info"]["output-node-id"]), n.get(o["info"]["input-node-id"])) for o in d if o["type"].endswith(":Link")})
def defaults(): return sorted(re.findall(r"key:'(default\.audio\.\w+)' value:'(.*?)'", sh("pw-metadata", "-n", "default")))
def children(): return [l for l in sh("ps", "-eo", "pid,args").splitlines() if R in l and re.search(r"pipewire -c|pw-loopback", l) and "ps -eo" not in l] + [l for l in sh("ps", "-eo", "pid,args").splitlines() if "slosh_hear_in" in l and open(f"/proc/{l.split()[0]}/cgroup").read() == open("/proc/self/cgroup").read()]
# The visualizer's helper, built here
B = R + "/bin"; os.makedirs(B); os.environ["SLOSH_BIN"] = B
if len(sys.argv) > 1 and sys.argv[1] == "viz": subprocess.run(["gcc", "-O2", "-I/usr/include/pipewire-0.3", "-I/usr/include/spa-0.2", "-D_REENTRANT", "-o", B + "/slosh-bands", os.path.dirname(HERE) + "/sound/bands.c", "-lpipewire-0.3", "-lm"], check=True)
# A little AutoEQ of our own, so that no test goes online
os.environ["SLOSH_AUTOEQ"] = f"file://{R}/autoeq"; os.makedirs(R + "/autoeq/tester/over ear/Zeta One"); os.makedirs(R + "/autoeq/tester/over ear/Zeta Two")
open(R + "/autoeq/INDEX.md", "w").write("# Index\n- [Zeta One](./tester/over%20ear/Zeta%20One) by tester on rig\n- [Zeta Two](./tester/over%20ear/Zeta%20Two) by tester on rig\n- [Evil](./../../etc) by nobody\n")
open(R + "/autoeq/tester/over ear/Zeta One/Zeta One ParametricEQ.txt", "w").write("Preamp: -6.0 dB\nFilter 1: ON LSC Fc 105 Hz Gain 6.0 dB Q 0.70\nFilter 2: ON PK Fc 1000 Hz Gain -4.0 dB Q 2.00\nFilter 3: ON HSC Fc 8000 Hz Gain 5.0 dB Q 0.70\n")
open(R + "/autoeq/tester/over ear/Zeta Two/Zeta Two ParametricEQ.txt", "w").write("Preamp: -3.0 dB\nFilter 1: ON PK Fc 250 Hz Gain 3.0 dB Q 1.00\n")
exec(open(HERE + "/mouse.py").read().split("pills=st()")[0].replace("__file__", "HERE + '/x.py'", 1))
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def put(k, v, wait=.5): call("slosh", "set", k, json.dumps(v)); time.sleep(wait)
def act(what, value=""): return json.loads(call("probe", "act", "lab", what, value) or "null")
def node(name): return next((o["id"] for o in json.loads(sh("pw-dump")) if o["type"].endswith(":Node") and o["info"]["props"].get("node.name") == name), None)
def near(a, b, by=1.0): return abs(a - b) <= by
def play(name, *more): return bg("pw-play", "-P", "{ node.name=%s application.name=%s application.process.binary=%s }" % (name, name, name), *more, f"{R}/{name}.wav")
def speak(list, loud=2000):
    tones("voice", list, loud); p = bg("pw-play", "--target", "0", "-P", "{ node.name=voice node.autoconnect=false }", R + "/voice.wav"); time.sleep(.8)
    for c in ("FL", "FR"): sh("pw-link", "voice:output_" + c, "mic_feed:input_" + c)
    return p
def nothing_left(why):
    for _ in range(20):
        if not children(): break
        time.sleep(.1)
    ok(why, not children(), children())
PART = sys.argv[1] if len(sys.argv) > 1 else "eq"
before = defaults(); ok("it finds the tools, and starts with everything off", act("")["there"] and act("")["running"] == [False] * 3 and not children(), act(""))

if PART == "eq":
    tones("song", BANDS, 1500); song = play("song"); time.sleep(1); plain = levels(BANDS, "real_a", True); clean = graph()
    ok("the test tone arrives", all(near(db(plain[b], 1500), 0) for b in BANDS), plain)
    want = [6, 0, -6, 0, 0, 9, 0, 0, -9, 0]; put("eqGains", ",".join(map(str, want))); put("eqOn", True, 2)
    # What the bands should add up to, from Slosh's own curve, against what comes out
    def curve(gains, q, freqs=BANDS):
        def one(f, c, q, g):
            a = 10 ** (g / 40); w0 = 2 * math.pi * c / 48000; w = 2 * math.pi * f / 48000; al = math.sin(w0) / 2 / q; k = -2 * math.cos(w0)
            s = lambda x, y, z: (x + y * math.cos(w) + z * math.cos(2 * w)) ** 2 + (y * math.sin(w) + z * math.sin(2 * w)) ** 2
            return 10 * math.log10(s(1 + al * a, k, 1 - al * a) / s(1 + al / a, k, 1 - al / a))
        return {f: sum(one(f, c, q, g) for c, g in zip(freqs, gains) if g) for f in BANDS}
    def heard(): h = levels(BANDS, "real_a", True); return {b: db(h[b], plain[b]) for b in BANDS}
    def same(a, b, by=.7): return all(near(a[k], b[k], by) for k in BANDS)
    h = heard(); ok("every band does what its slider says", same(h, curve(want, 1.41)), (h, curve(want, 1.41)))
    ok("apps go through it, and the devices stay", ("song", "slosh_eq") in graph() and ("slosh_eq_out", "real_a") in graph() and defaults() == before, (graph(), defaults()))
    kids = children(); put("eqWidth", 4); h = heard(); ok("width works", same(h, curve(want, 4)), h)
    put("eqLevel", -6); h = heard(); c = curve(want, 4); ok("loudness works", same(h, {k: c[k] - 6 for k in c}), h); put("eqLevel", 0); put("eqWidth", 1.41)
    act("band", "5 0"); act("band", "0 0"); time.sleep(.4); h = heard(); c = curve([0, 0, -6, 0, 0, 0, 0, 0, -9, 0], 1.41); ok("one band moves alone", same(h, c), (h, c))
    act("use", "Bass"); a = act("save", "My bass=;"); act("use", "Flat"); f = act("")["preset"]; act("use", "My bass"); r = act(""); ok("presets can be saved and used", a == "My bass" and f == "Flat" and r["preset"] == "My bass" and r["gains"][:4] == [4, 7, 6, 2], (a, f, r)); act("forget", "My bass"); ok("and deleted", act("")["own"] == [])
    ok("none of that started it over", children() == kids, (kids, children()))
    put("eqFreqs", "60, 1000, 12000", 2); act("use", "Treble"); r = act(""); ok("presets fit other bands", r["gains"] == [0, 1, 5.5] and r["preset"] == "Treble", r)
    put("eqGains", "0,12,0", 1); h = heard(); ok("and those bands work", near(h[1000], 12, .5) and near(h[62], 0, .5), h)
    sh("wpctl", "set-default", str(node("real_b"))); time.sleep(1); g = graph(); ok("it follows to another output", ("slosh_eq_out", "real_b") in g and ("song", "slosh_eq") in g, g); sh("wpctl", "set-default", str(node("real_a"))); time.sleep(.6)
    ok("Slosh hides it from the outputs", sorted(act("")["sinks"]) == ["real_a", "real_b"], act("")["sinks"])
    put("eqOn", False, 5.5); g = graph(); ok("off is exactly as before", g == clean and not children(), (g, clean, children())); song.kill()

TONES = [31, 62, 100, 150, 250, 500, 1000, 2600, 5000, 8000, 12000]
def heard(plain, list=TONES): x = record()[0]; return {hz: round(20 * math.log10(max(size(x, hz), 1e-7) / plain[hz]), 1) for hz in list}
if PART == "tone":
    tones("song", TONES, 900); song = play("song"); time.sleep(1); x = record()[0]; plain = {hz: size(x, hz) for hz in TONES}; clean = graph(); base = rms(x)
    ok("the test tones arrive", all(near(20 * math.log10(plain[hz] / (900 / 32768)), 0, .2) for hz in TONES), plain)
    put("eqOn", True, 0); put("bass", 100, 2.5); kids = children(); h = heard(plain); ok("Bass lifts the lows and leaves the rest", 8.5 < h[31] < 10.5 and h[62] > 7.5 and all(abs(h[k]) < .6 for k in (1000, 2600, 8000)), h)
    put("bass", -100); h = heard(plain); ok("and lowers them", h[62] < -7.5 and abs(h[1000]) < .6, h); put("bass", 0)
    put("vocals", 100); h = heard(plain); ok("Vocals lifts the voice", 9 < h[2600] < 10.5 and h[62] < .6, h); put("vocals", 0)
    put("treble", 100); h = heard(plain); ok("Treble lifts the highs", h[12000] > 8.5 and abs(h[250]) < .6, h); put("treble", 0)
    put("bassBoost", 100); h = heard(plain); ok("Bass Boost is a boost", h[62] > 8 and h[100] > 5 and all(-.5 < h[k] < .6 for k in (1000, 2600, 8000)), h); put("bassBoost", 0)
    put("bass", 100); put("strength", 0); h = heard(plain); ok("Strength 0 is none", all(abs(x) < .3 for x in h.values()), h); put("strength", -100); h = heard(plain); ok("below 0 turns it around", h[62] < -7.5, h); put("strength", 100)
    act("sliderBoost", "bass"); put("bass", 400); h = heard(plain); ok("a boosted slider goes to 400%", h[31] > 18, h)
    act("sliderBoost", "bass"); time.sleep(.3); ok("without Boost it is back in its range", call("slosh", "get", "bass") == "150", call("slosh", "get", "bass")); put("bass", 400); h = heard(plain); ok("and cannot be heard beyond it", h[31] < 14, h); put("bass", 0)
    ok("none of that started it over", children() == kids, (kids, children()))
    put("treble", 100); act("plain", "1"); time.sleep(.5); h = heard(plain); ok("comparing lets the plain sound through", all(abs(x) < .2 for x in h.values()) and children() == kids, h); act("plain", "0"); time.sleep(.3); h = heard(plain); ok("and back", h[12000] > 8, h)
    a = act("saveLab", "Bright"); put("treble", 0); put("bass", 50); act("useLab", "Bright"); time.sleep(.3); r = act(""); ok("a preset for the whole page", a == "Bright" and r["lab"] == "Bright" and call("slosh", "get", "bass") == "0" and call("slosh", "get", "treble") == "100", r["lab"]); act("forgetLab", "Bright"); ok("and it can be deleted", act("")["labs"] == [])
    song.kill(); music("record"); song = play("record"); put("treble", 0, 1); a = parts(record()[0])
    for k in ("bassBoost", "bass"): put(k, 100); d = [round(y - x, 1) for x, y in zip(a, parts(record()[0]))]; print("    ", k, "on loud music: all, lows, mids", d); ok(f"{k} on loud music: the lows go up, and the rest stays", d[1] > 4.5 and d[2] > -1, d); put(k, 0)
    song.kill(); song = play("song"); time.sleep(1)
    put("eqOn", False, 0); put("treble", 0, 5.5); x = record()[0]; h = {hz: 20 * math.log10(size(x, hz) / plain[hz]) for hz in TONES}; ok("all off is the sound without Slosh", graph() == clean and not children() and all(abs(d) < .02 for d in h.values()) and near(rms(x), base, 1e-4), (graph(), h)); song.kill()

if PART == "presets":
    T = list(range(60, 151, 10)) + [250, 1000, 3000, 8000]; tones("song", T, 700); song = play("song"); time.sleep(1); x = record()[0]; plain = {hz: size(x, hz) for hz in T}; put("eqOn", True, 2.5); got = {}
    for name in ("Bass", "Deep bass", "Punchy bass", "Warm bass", "Hip-hop"):
        act("use", name); time.sleep(.3); h = got[name] = heard(plain, T); least = min(h[hz] for hz in T if hz <= 150) - h[1000]
        ok(f"{name}: 60 to 150 Hz up by {least:.1f} dB or more against 1 kHz", least >= 5, h); ok("  and the rest is not quieter", min(h[250], h[1000], h[3000], h[8000]) > -.3, h)
    act("use", "Podcast"); time.sleep(.3); h = heard(plain, T); ok("Podcast takes the rumble away", h[60] < -5 and h[3000] > 2, h); song.kill()

if PART == "boost":
    tones("song", [60, 440, 1000, 5000], 2500); song = play("song"); time.sleep(1)
    act("volume", ".5"); time.sleep(.4); before_ = act("")["volume"]; quiet = rms(record()[0]); act("boost", "1"); time.sleep(2.5); r = act(""); now = rms(record()[0])
    ok("Sound Boost starts at the loudness you had", near(r["volume"], .5, .01) and near(20 * math.log10(now / quiet), 0, .3), (before_, r["volume"], quiet, now))
    song.kill(); music("record"); song = play("record"); time.sleep(.8); out = []
    for v in ("1", "1.5", "2", "3", "4"): act("volume", v); time.sleep(.5); x = record()[0]; out.append(round(20 * math.log10(rms(x)), 1)); top = max(map(abs, x))
    ok("loud music gets louder all the way to 400%", all(b > a + .4 for a, b in zip(out, out[1:])) and out[-1] - out[0] > 6 and top < 1, (out, top)); song.kill(); song = play("song"); time.sleep(.8)
    act("volume", "1"); time.sleep(.5); one = record()[0]; act("volume", "2"); time.sleep(.5); two = record()[0]; r = act(""); ok("200% is louder", near(r["device"], 1, .01) and near(r["volume"], 2, .01) and rms(two) > rms(one) * 1.3, (r["device"], r["volume"], rms(one), rms(two)))
    act("volume", "4"); time.sleep(.5); l, r_ = record(); ok("and 400% stays under full scale", max(max(map(abs, l)), max(map(abs, r_))) <= 1 and rms(l) > rms(two), max(map(abs, l)))
    sh("wpctl", "set-volume", str(node("real_a")), "0.6"); time.sleep(.8); r = act(""); ok("turned down elsewhere, it is what it says", near(r["volume"], .6, .01), r["volume"])
    act("volume", "2"); time.sleep(.3); act("boost", "0"); time.sleep(5.5); r = act(""); ok("off is 100% at most", near(r["volume"], 1, .01) and not children(), r["volume"])
    put("volumeMax", 150); act("volume", "1.4"); time.sleep(.5); a = rms(record()[0]); act("boost", "1"); time.sleep(2.5); r = act(""); b = max(map(abs, record()[0])); ok("from a device above 100% it takes the loudness over", near(r["device"], 1, .01) and r["volume"] > 2.5 and b <= 1, (a, r["volume"], b)); song.kill()

if PART == "most":      # Everything at its most
    tones("song", [60, 440, 1000, 5000], 7500); song = play("song"); time.sleep(1)
    act("volume", "1"); time.sleep(.3); put("eqOn", True, 0); put("eqGains", ",".join(["12"] * 10), 0)
    for k in ("bassBoost", "bass", "vocals", "treble", "strength", "distortion", "reverb", "echo"): act("sliderBoost", k); put(k, 400, 0)
    put("room", 80, 0)
    act("boost", "1"); time.sleep(3); act("volume", "4"); time.sleep(1); l, r_ = record(seconds=3); peak = max(max(map(abs, l)), max(map(abs, r_))); ok("everything at 400% never goes over full scale", .5 < peak <= 1, peak)
    put("pitch", 5, 3); act("volume", "4"); l, r_ = record(seconds=3); peak = max(max(map(abs, l)), max(map(abs, r_))); ok("with pitch too", .3 < peak <= 1, peak); ok("and the filter is still running", act("")["problem"] == "" and act("")["running"][0], act("")["problem"]); song.kill()

if PART in ("pitch", "distort"): tones("song", [440], 5000); song = play("song"); time.sleep(1); x = record()[0]; plain = size(x, 440)
if PART == "pitch":
    def loudest(x, near_): return max(range(int(near_ * .9), int(near_ * 1.1) + 1), key=lambda hz: size(x[:24000], hz))
    for semi in (12, -12, 5, -3.5, .5):
        put("pitch", semi, 2.2 if semi == 12 else .8); want = 440 * 2 ** (semi / 12); x = record()[0]; got = loudest(x, want); ok(f"pitch {semi:+}: {want:.0f} Hz", near(got, want, max(2, want * .006)) and size(x, 440) < plain / 3 if abs(semi) > 1 else near(got, want, 3), (got, want))
    act("sliderBoost", "pitch"); put("pitch", 24, .8); x = record()[0]; ok("boosted to two octaves", near(loudest(x, 1760), 1760, 8), loudest(x, 1760)); act("sliderBoost", "pitch"); time.sleep(.2); ok("and back to one", call("slosh", "get", "pitch") == "12")
    kids = children(); put("pitch", 0, .5); put("pitch", 2, .5); ok("a slider going past 0 starts nothing over", children() == kids, (kids, children())); put("pitch", 0, 5.5); ok("at 0 it is not there at all", not children(), children()); song.kill()
if PART == "distort":
    def harm(x): return math.sqrt(sum(size(x, 440 * k) ** 2 for k in range(2, 12))) / size(x, 440)
    out = []
    for p in (0, 10, 50, 100): put("distortion", p, 2 if p == 10 else .6); x = record()[0]; out.append((round(harm(x), 3), round(20 * math.log10(rms(x) / (plain / 2 ** .5)), 1)))
    act("sliderBoost", "distortion"); put("distortion", 400, .6); x = record()[0]; out.append((round(harm(x), 3), round(20 * math.log10(rms(x) / (plain / 2 ** .5)), 1))); print("     distortion at 0, 10, 50, 100, 400: overtones and loudness in dB", out)
    ok("distortion grows from warm to heavy", all(a[0] < b[0] for a, b in zip(out, out[1:-1])) and out[1][0] < .05 and out[3][0] > .15 and all(abs(o[1]) < 9 for o in out), out); act("sliderBoost", "distortion"); put("distortion", 0, 3)
    song.kill(); music("record"); song = play("record"); time.sleep(1); a = parts(record()[0]); out = {}
    for p in (1, 30, 50, 60, 100): put("distortion", p, .6); out[p] = [round(y - x, 1) for x, y in zip(a, parts(record()[0]))]
    kids = children()
    ok("distorted loud music is as loud as before", all(abs(o[0]) < 3 and abs(o[2]) < 8 for o in out.values()), out)
    song.kill(); time.sleep(1); hush = rms(record()[0]); song = play("record"); time.sleep(1); o = [round(y - x, 1) for x, y in zip(a, parts(record()[0]))]; ok("silence stays silent, and the music returns after it", hush < 1e-4 and abs(o[0]) < 3 and abs(o[2]) < 8, (hush, o))
    put("distortion", 0, 1); put("reverb", 60, 1); put("room", 90); put("damping", 40); put("echo", 30); put("reverb", 0, 1); put("echo", 0); put("room", 50); put("damping", 0); put("reverb", 60, 1); ok("no effect starts anything over", children() == kids, (kids, children())); song.kill(); song = play("song"); time.sleep(1)
    put("reverb", 60, 2.5); song.kill(); time.sleep(.05); l, r_ = record(seconds=.8, settle=0); ok("reverb rings on, wide", rms(l) > 1e-4 and rms([a - b for a, b in zip(l, r_)]) > rms(l) * .2, (rms(l), rms(r_))); put("reverb", 0, 1)
if PART == "beside":    # A click a second, to see each effect beside the song
    with wave.open(R + "/click.wav", "wb") as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(48000); f.writeframes((struct.pack("<hh", 16000, 16000) * 24 + bytes(4 * 47976)) * 30)
    def after():        # What follows a click, by how many seconds later, against the click
        x = record(seconds=2.2)[0]; at = max(range(48000), key=lambda i: abs(x[i])); top = max(map(abs, x[at:at + 48])); return lambda a, b: max(map(abs, x[at + int(a * 48000):at + int(b * 48000)])) / top, top
    put("eqOn", True, 0); put("reverb", 0, 2); click = play("click"); time.sleep(1); dry, loud = after(); put("echo", 50, .5); wet, now = after()
    ok("echo comes back every 0.3 s, weaker each time", dry(.1, .9) < .01 and near(wet(.29, .31), .5, .06) and near(wet(.59, .61), .175, .04) and wet(.1, .28) < .03, (wet(.29, .31), wet(.59, .61), wet(.1, .28))); ok("  and the click stays", now > loud * .85, (loud, now)); put("echo", 0)
    put("reverb", 100, .6); wet, now = after(); short = wet(.5, .9); put("room", 100, .6); long = after()[0](.5, .9); ok("reverb leaves the click alone, and Room size makes it ring longer", now > loud * .85 and wet(.05, .2) > .002 and long > short * 3, (loud, now, wet(.05, .2), short, long)); click.kill(); put("reverb", 0); put("room", 50)
    tones("soft", [440], 300); soft = play("soft"); time.sleep(1); a = rms(record()[0]); put("distortion", 100, .6); b = rms(record()[0]); ok("distortion does not blast what is turned down", b < a * 1.6, (a, b)); soft.kill()
if PART == "moods":
    tones("song", [100, 440, 1000, 6000], 3000); song = play("song"); time.sleep(1); T = [100, 440, 1000, 6000]; x = record()[0]; plain = {hz: size(x, hz) for hz in T}
    FX = ("slowed style", "nightcore style", "8D", "vinyl", "radio", "concert hall", "next room", "underwater"); half = sys.argv[2] if len(sys.argv) > 2 else ""
    for fx in FX[:4] if half == "1" else FX[4:] if half == "2" else FX:
        put("outFx", fx, 2.2); l, r_ = record(seconds=1); h = {hz: round(20 * math.log10(max(size(l, hz), 1e-7) / plain[hz]), 1) for hz in T}; peak = max(max(map(abs, l)), max(map(abs, r_))); print(f"     {fx:16} {h}  loudness {20 * math.log10(max(rms(l), 1e-7) / rms(x)):.1f} dB, right {20 * math.log10(max(rms(r_), 1e-7) / rms(x)):.1f} dB")
        good = {"slowed style": size(l, 841) > plain[1000] / 4, "nightcore style": size(l, 1260) > plain[1000] / 4, "8D": abs(rms(l) - rms(r_)) > .02 * rms(l), "vinyl": h[6000] < h[1000], "radio": h[100] < -15 and h[1000] > -3, "concert hall": rms(l) > 0, "next room": h[6000] < -30 and h[100] > 0, "underwater": h[6000] < -30}[fx]
        ok(f"{fx} is heard", good and peak <= 1 and act("")["problem"] == "" and rms(l) > rms(x) * .15, (h, peak, act("")["problem"]))
    put("outFx", "none", 5.5); ok("and none is nothing", not children(), children()); song.kill()

if PART == "phones":
    T = [31, 250, 1000, 12000]; tones("song", T, 2000); song = play("song"); time.sleep(1); x = record()[0]; plain = {hz: size(x, hz) for hz in T}
    H = lambda: act("")["headphones"]; default = lambda n: (sh("wpctl", "set-default", str(node(n))), time.sleep(1.6))
    ok("nothing is loaded by itself", not os.path.exists(os.environ.get("SLOSH_CONFIG", R) + "/autoeq.md"), os.listdir(R))
    act("phones", "zeta"); time.sleep(1); f = H()["found"]; ok("a search finds them", [x["name"] for x in f] == ["Zeta One", "Zeta Two"], H()); act("phones", "evil"); time.sleep(.4); ok("a path out of the list is not offered", H()["found"] == [], H()["found"])
    act("phones", "zeta one"); time.sleep(.3); act("phone", "0"); time.sleep(3); h = heard(plain, T); ok("the profile is heard: shelves, a band and its preamp", near(h[31], 0, .5) and near(h[250], -5.7, .8) and near(h[1000], -10, .5) and near(h[12000], -1.5, .8), h); one = H()["name"]
    act("link", "1"); default("real_b"); ok("it goes when another output comes", H()["name"] == "" and H()["output"] == "real_b", H())
    act("phones", "zeta two"); time.sleep(.3); act("phone", "0"); time.sleep(.8); two = H()["name"]; default("real_a"); ok("and comes back with its own", H()["name"] == one and two != one, (H()["name"], two))
    default("real_b"); ok("the one before returns", H()["name"] == two, H()["name"]); default("real_a")
    put("headphones", "", 1.5); ok("what you change by hand stays", H()["name"] == "" and H()["linked"] == one, H()); default("real_b"); default("real_a"); ok("until the output changes again", H()["name"] == one, H())
    sh("pw-cli", "destroy", str(node("real_a"))); time.sleep(2); ok("unplugging counts too", H()["output"] == "real_b" and H()["name"] in ("", two), H()); device("real_a", "Audio/Sink", 1000); time.sleep(2.2); ok("and plugging in", H()["name"] == one, H())
    open(R + "/My curve.txt", "w").write("GraphicEQ: 20 0; 100 0; 500 -6; 2000 -6; 8000 0; 20000 0"); act("import", f"file://{R}/My%20curve.txt"); time.sleep(2); h = heard(plain, T); ok("a GraphicEQ file of your own", H()["name"] == "My curve" and near(h[1000], -6, 1) and near(h[31], 0, 1), (H()["name"], h))
    open(R + "/junk.txt", "w").write("hello"); act("import", R + "/junk.txt"); time.sleep(.5); ok("a wrong file is refused", H()["problem"] != "" and H()["name"] == "My curve", H()); ok("a shared profile leaves the headphones out", "My curve" not in json.dumps(json.loads(call("slosh", "export") or "{}")) if "export" in call("show") else True)
    shot("lab-phones"); song.kill()

if PART == "apps":
    tones("song", [440], 2000); tones("game", [1000], 2000); song = play("song"); game = play("game"); time.sleep(1); put("eqOn", True, 0); call("slosh", "page", "lab"); act("tab", "apps"); time.sleep(3)
    to = lambda a: sorted({l[1] for l in graph() if l[0] == a}); ok("both go through the effects", to("song") == ["slosh_eq"] == to("game"), graph())
    act("route", "song real_b"); time.sleep(1.2); ok("an output of its own, past the effects", to("song") == ["real_b"] and to("game") == ["slosh_eq"], graph()); shot("lab-apps")
    song.kill(); song.wait(); time.sleep(1); shot("lab-apps-silent"); song = play("song"); time.sleep(1.8); ok("remembered when the app comes back", to("song") == ["real_b"], graph())
    call("slosh", "close"); time.sleep(.5); song.kill(); song.wait(); time.sleep(.6); song = play("song"); time.sleep(1.8); ok("with the page closed too", to("song") == ["real_b"], graph())
    sh("pw-cli", "destroy", str(node("real_b"))); time.sleep(1.5); ok("without the device it plays on the default", to("song") == ["slosh_eq"], graph()); device("real_b", "Audio/Sink", 900); time.sleep(2); ok("and returns with it", to("song") == ["real_b"], graph())
    call("slosh", "quick"); time.sleep(1.2); shot("lab-quick-apps"); t = json.loads(call("probe", "tiles")); s = t["spots"]["volume"]; ok("quick settings shows the apps right away", near(s[3], 42 + 2 * 48, 2), s)
    x, y = s[0] + s[2] / 2 - 21, s[1] - s[3] / 2 + 48 + 48 + 21; mouse(f"m {x} {y} w 80 d 272 w 40 u 272 w 1000"); shot("lab-quick-pick"); t = json.loads(call("probe", "tiles")); u = t["spots"]["volume"]; ok("an app's button shows the outputs", near(u[3], s[3] + 3 * 32 + 6, 2), u)
    top = u[1] - u[3] / 2 + 48 + 48 + 48; mouse(f"m {u[0]} {top + 16} w 80 d 272 w 40 u 272 w 1500"); ok("and Default puts it back", to("song") == ["slosh_eq"] and act("")["routes"] == {}, (graph(), act("")["routes"])); song.kill(); game.kill()

if PART == "follow":    # Apps that were sent to a device by themselves or by Plasma come along with the main output
    server.append(bg("pipewire-pulse")); time.sleep(1); [tones(n, [hz], 2000) for n, hz in (("game", 1000), ("moved", 440), ("song", 250), ("tied", 700))]
    chat = bg("pacat", "--playback", "--device=real_b", "--client-name=chat", "--stream-name=chat", "--property=application.process.binary=chat", "--property=node.name=chat", "/dev/zero")     # As Discord does it
    game = play("game"); moved = play("moved"); song = play("song"); tied = bg("pw-play", "--target", "real_b", "-P", "{ node.name=tied node.link-group=tied }", R + "/tied.wav"); time.sleep(1)
    sh("pw-metadata", "-n", "default", str(node("moved")), "target.object", "real_b", "Spa:String"); time.sleep(.8)
    to = lambda a: sorted({l[1] for l in graph() if l[0] == a})
    def until(done, seconds=5):
        end = time.time() + seconds
        while not done() and time.time() < end: time.sleep(.1)
        time.sleep(.3); return done()
    ok("two play on a device of their own, past the default", to("chat") == ["real_b"] == to("moved") and to("game") == ["real_a"], graph())
    act("choose", "real_a"); ok("picking the main output brings them along, with nothing open", until(lambda: to("chat") == ["real_a"] == to("moved")), graph()); ok("  but not a filter or loopback", to("tied") == ["real_b"], graph())
    act("choose", "real_b"); ok("and to another one", until(lambda: to("chat") == ["real_b"] == to("moved") == to("game")), graph()); act("choose", "real_a"); until(lambda: to("game") == ["real_a"])
    call("slosh", "page", "lab"); act("tab", "apps"); time.sleep(1); act("route", "song real_b"); until(lambda: to("song") == ["real_b"]); act("choose", "real_a"); time.sleep(1.2); ok("an app with an output from Slosh keeps it", to("song") == ["real_b"] and act("")["routes"] == {"song": "real_b"}, graph())
    chat.kill(); chat.wait(); chat = bg("pacat", "--playback", "--device=real_b", "--client-name=chat", "--stream-name=chat", "--property=application.process.binary=chat", "--property=node.name=chat", "/dev/zero")
    ok("where an app really plays is shown", until(lambda: act("").get("playing", {}).get("chat") == "real_b") and act("")["playing"]["game"] == "" and act("")["playing"]["song"] == "real_b", (act("").get("playing"), graph())); shot("lab-follow")
    act("route", "chat"); ok("Default output brings that one back", until(lambda: to("chat") == ["real_a"]) and act("").get("playing", {}).get("chat") == "", graph())
    act("route", "chat real_b"); until(lambda: to("chat") == ["real_b"]); act("route", "chat"); ok("also after an output from Slosh", until(lambda: to("chat") == ["real_a"]), graph())
    put("eqOn", True, 2); act("choose", "real_a"); ok("and it goes through the effects", until(lambda: to("chat") == ["slosh_eq"] == to("game")) and act("").get("playing", {}).get("chat") == "", graph())
    [p.kill() for p in (chat, game, moved, song, tied)]

if PART == "each":      # A sound of its own for an app
    tones("song", [62, 1000], 2000); tones("game", [100, 12000], 2000); song = play("song"); game = play("game"); time.sleep(.6)
    T = [62, 100, 1000, 12000]; hear = lambda at="real_a": (lambda x: {hz: size(x, hz) for hz in T})(record(at, settle=.3)[0]); plain = hear(); up = lambda h: {hz: round(20 * math.log10(max(h[hz], 1e-7) / plain[hz]), 1) for hz in T}
    to = lambda a: sorted({re.sub(r"\.\d+", "", l[1]) for l in graph() if l[0] == a}); out = lambda a="song": sorted({l[1] for l in graph() if re.fullmatch(r"slosh_app_%s\.\d+_out" % a, l[0])})
    def until(done, seconds=6):
        end = time.time() + seconds
        while not done() and time.time() < end: time.sleep(.1)
        time.sleep(.3); return done()
    own = lambda key, k, v: act("ownSet", f"{key} {k} {json.dumps(v)}")
    act("own", "song 1"); ok("an app gets a filter of its own, and the other app none", until(lambda: to("song") == ["slosh_app_song"] and out() == ["real_a"]) and to("game") == ["real_a"], graph())
    h = up(hear()); ok("which changes nothing yet", all(abs(x) < .3 for x in h.values()), h)
    kids = children(); own("song", "bass", 100); time.sleep(.6); h = up(hear()); ok("its bass is only its own", h[62] > 7 and all(abs(h[k]) < .8 for k in (100, 1000, 12000)), h); ok("and goes in live", children() == kids)
    put("eqOn", True, 0); put("treble", 100, 2.5); h = up(hear()); ok("the sound for everything leaves it alone", to("game") == ["slosh_eq"] and h[12000] > 7 and abs(h[1000]) < .8 and h[62] > 7, (h, graph()))
    ok("neither shows in the other", call("slosh", "get", "bass") == "0" and act("")["sounds"]["song"]["values"] == {"bass": 100}, act("")["sounds"])
    put("boostOn", True, 0); put("boostAt", 200, .8); h = up(hear()); ok("Sound Boost is for all", abs(h[1000] - 6) < 1 and h[12000] > 12, h); put("boostOn", False, .3)
    act("phones", "zeta two"); time.sleep(.5); act("phone", "0"); time.sleep(2.5); h = up(hear()); ok("and so is the headphone profile", abs(h[1000] + 3) < .9, h); put("headphones", "", 2.5)
    kids = children(); own("song", "outFx", "radio"); ok("a mood swaps its filter", until(lambda: not set(kids) <= set(children()) and len(children()) == 2 and to("song") == ["slosh_app_song"]), (children(), graph())); h = up(hear()); ok("  and is heard", h[62] < -10 and h[1000] > -4, h); own("song", "outFx", "none"); time.sleep(2)
    a = act("saveLab", "Mine"); act("ownUse", "song Mine"); time.sleep(.4); v = act("")["sounds"]["song"]["values"]; ok("your saved sounds work for an app too", v == {"eqOn": True, "treble": 100}, v); act("ownUse", "song"); ok("and neutral is neutral", act("")["sounds"]["song"]["values"] == {}); act("forgetLab", "Mine")
    # Outputs
    default = lambda n: sh("wpctl", "set-default", str(node(n))); default("real_b"); ok("it goes along with the default output", until(lambda: out() == ["real_b"]), graph()); default("real_a"); until(lambda: out() == ["real_a"])
    act("route", "song real_b"); ok("an app with an output of its own keeps its sound there", until(lambda: out() == ["real_b"]) and to("song") == ["slosh_app_song"], graph()); act("route", "song"); ok("and comes back", until(lambda: out() == ["real_a"]) and to("song") == ["slosh_app_song"], graph())
    second = play("song"); ok("another stream of it joins", until(lambda: sum(l[0] == "song" for l in graph()) and "real_a" not in to("song") and "slosh_eq" not in to("song")), graph()); second.kill()
    song.kill(); song.wait(); time.sleep(.6); own("song", "bass", 50); song = play("song"); ok("remembered when the app comes back", until(lambda: to("song") == ["slosh_app_song"]), graph())
    ok("and written down", until(lambda: json.load(open(env["SLOSH_CONFIG"] + "/devices.json"))["sounds"]["song"]["values"] == {"bass": 50}))
    act("own", "song 0"); ok("off, it is part of everything again", until(lambda: to("song") == ["slosh_eq"] and len(children()) == 1), (graph(), children())); ok("  but kept", act("")["sounds"]["song"]["values"] == {"bass": 50})
    act("own", "song 1"); act("own", "game 1"); ok("two at once", until(lambda: to("song") == ["slosh_app_song"] and to("game") == ["slosh_app_game"]), graph())
    [sh("pw-cli", "destroy", str(node(n))) for n in ("real_a", "real_b")]; time.sleep(1.2); d = act("")["sink"]; ok("without any device, a filter does not pass for one", d == "", d); device("real_a", "Audio/Sink", 1000); device("real_b", "Audio/Sink", 900); ok("and all is back with it", until(lambda: out() == ["real_a"] == out("game") and to("song") == ["slosh_app_song"]), graph())
    act("ownForget", "song"); act("ownForget", "game"); put("treble", 0, 0); put("eqOn", False, 0); ok("forgotten, nothing is left", until(lambda: not children() and to("song") == ["real_a"] == to("game"), 9) and act("")["sounds"] == {}, (children(), graph())); song.kill(); game.kill()
if PART == "each2":     # Without pausing the player, and with the pointer
    tones("song", [440], 5000, 200); music = ["pw-play", "-P", "{ node.name=song application.name=song application.process.binary=song }", R + "/song.wav"]
    song = subprocess.Popen([sys.executable, "-c", f"import subprocess, sys; sys.argv = ['song.py', 'alpha:Song:Playing']; subprocess.Popen({music}); exec(open({HERE + '/song.py'!r}).read())"], stdin=subprocess.PIPE, stdout=open(R + "/calls", "w")); time.sleep(1.5)
    paused = lambda: open(R + "/calls").read().split("\n")[:-1]; mine = lambda: any(l[0] == "song" and l[1].startswith("slosh_app_song.") for l in graph())
    def during(do, seconds):
        """The longest silence in ms of all that is heard meanwhile"""
        f = R + "/long.raw"; p = bg("pw-record", "--raw", "--format", "f32", "--rate", "48000", "--channels", "2", "-P", "{ node.name=recorder node.autoconnect=false }", f); time.sleep(.4)
        [sh("pw-link", f"real_a:monitor_{c}", f"recorder:input_{c}") for c in ("FL", "FR")]; time.sleep(.3); do(); time.sleep(seconds); p.send_signal(signal.SIGINT); p.wait()
        d = array.array("f", open(f, "rb").read()[:os.path.getsize(f) // 8 * 8])[::2]; at = next(i for i, x in enumerate(d) if abs(x) > .01); most = run = 0
        for x in d[at:]: run = run + 1 if abs(x) < 1e-3 else 0; most = max(most, run)
        return round(most / 48, 1)
    for what, do, wait, there in (("its own sound on", lambda: act("own", "song 1"), 2.5, True), ("reverb", lambda: act("ownSet", "song reverb 40"), 1, True), ("a mood", lambda: act("ownSet", 'song outFx "radio"'), 2.5, True), ("pitch", lambda: act("ownSet", "song pitch 3"), 2.5, True), ("off", lambda: act("own", "song 0"), 2.5, False)):
        was = len(paused()); gap = during(do, wait); ok(f"{what}: no pause, {gap} ms of silence", paused()[was:] == [] and gap < 120 and mine() == there, (paused()[was:], gap, graph()))
    act("own", "song 1"); time.sleep(2); was = len(paused()); os.kill(int(next(l for l in children() if "slosh-app" in l).split()[0]), signal.SIGKILL); time.sleep(3); ok("a filter that dies comes back", mine(), (children(), graph()))
    was = len(paused()); gap = during(q.terminate, 1.5); nothing_left("quitting Slosh ends it"); ok(f"without a pause, {gap} ms of silence", paused()[was:] == [] and gap < 120 and ("song", "real_a") in graph(), (paused()[was:], gap, graph()))
    q = subprocess.Popen(["qs", "-p", D], env=env, stdout=open(S + "/mouse.txt", "w"), stderr=subprocess.STDOUT); time.sleep(5); ok("started again, it has its sound", mine(), graph())
    call("slosh", "page", "lab"); act("tab", "each"); act("pick", "song"); time.sleep(1.5); shot("lab-each"); was = act("")["sounds"]["song"]["values"]
    def press(x, y): mouse(f"m {x} {y} w 80 d 272 w 40 u 272 w 500")
    press(1263, 804); r = act(""); ok("a preset goes to the app only", r["sounds"]["song"]["values"] == {**was, "eqGains": "5,4,2,0,-1,-1,1,3,4,5"} and r["preset"] == "Flat", (r["sounds"], r["preset"]))
    press(1382, 441); ok("the switch turns it off", act("")["sounds"]["song"]["on"] is False, act("")["sounds"]); press(1382, 441); ok("and on", act("")["sounds"]["song"]["on"] is True); press(1328, 441); ok("the bin forgets it", act("")["sounds"] == {}, act("")["sounds"]); time.sleep(1); shot("lab-each-off")
    press(1382, 441); ok("the switch makes a new one", act("")["sounds"] == {"song": {"name": "Song", "values": {}, "on": True}}, act("")["sounds"]); act("ownForget", "song"); time.sleep(1)
    song.kill(); [os.kill(int(l.split()[0]), signal.SIGKILL) for l in sh("ps", "-eo", "pid,args").splitlines() if "pw-play" in l and R in l]

if PART == "viz":
    V = lambda: json.loads(call("probe", "part", "bands")); mine = lambda: [int(l.split()[0]) for l in sh("ps", "-eo", "pid,args").splitlines() if B + "/slosh-bands" in l and "ps -eo" not in l]
    def used(pid): f = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split(); return int(f[11]) + int(f[12])
    def state(n): return next(o["info"]["state"] for o in json.loads(sh("pw-dump")) if o["type"].endswith(":Node") and o["info"]["props"].get("node.name") == n)
    time.sleep(1); ok("in silence it is not there, and the output sleeps", not V()["on"] and len(mine()) == 1 and state("real_a") == "suspended", (V(), mine(), state("real_a")))
    a, b = used(q.pid), used(mine()[0]); time.sleep(6); print(f"     silence: Slosh {(used(q.pid) - a) / 6:.1f}%, its helper {(used(mine()[0]) - b) / 6:.1f}% of a core")
    tones("low", [60], 6000); tones("high", [9000], 6000, 30); tones("ding", [800], 6000, 1)
    p = play("ding"); p.wait(); time.sleep(.3); ok("a short sound does not move the bar", not V()["on"], V())
    p = play("low"); time.sleep(2.6); l = V(); top = lambda l: l["levels"].index(max(l["levels"])); ok("a low note is on the left", l["on"] and top(l) < 4, l); shot("viz-low"); p.kill(); p = play("high"); time.sleep(1.2); l = V(); ok("a high one on the right", l["on"] and top(l) > 18, l); shot("viz-high"); p.kill()
    # Something that moves like music: six notes, each with a beat of its own
    with wave.open(R + "/music.wav", "wb") as o: o.setnchannels(2); o.setsampwidth(2); o.setframerate(48000); o.writeframes(b"".join(struct.pack("<hh", *[int(sum(3500 / (1 + k / 2) * math.sin(2 * math.pi * hz * i / 48000) * (1 - (i / 48000 * (2 + k)) % 1) ** 2 for k, hz in enumerate((60, 150, 400, 1100, 3000, 8000))))] * 2) for i in range(48000 * 4)) * 12)
    p = play("music"); time.sleep(3); shot("viz-music")
    a, b = used(q.pid), used(mine()[0]); time.sleep(6); print(f"     music: Slosh {(used(q.pid) - a) / 6:.1f}%, its helper {(used(mine()[0]) - b) / 6:.1f}% of a core")
    for edge in ("left", "top", "right"): put("edge", edge, 1); shot("viz-" + edge); ok(f"it stays along the {edge} edge", V()["on"] and V()["watchers"] == 1, V())
    put("edge", "bottom", .8); put("trayViz", False, 1); ok("switched off, nothing listens", not mine() and V()["watchers"] == 0, (mine(), V()))
    a = used(q.pid); time.sleep(6); print(f"     music, switched off: Slosh {(used(q.pid) - a) / 6:.1f}% of a core"); put("trayViz", True, 2.6); ok("and on again", len(mine()) == 1 and V()["on"], V())
    put("hide", "auto-hide", 3); ok("nor for a hidden bar", not mine(), (mine(), V())); put("hide", "always", 1.6)
    put("eqOn", True, 2); put("eqGains", "0,0,0,0,0,0,0,0,12,12", 1); ok("it shows the output, after the equalizer", ("real_a", "slosh_bands") in graph(), graph()); put("eqOn", False, 1)
    p.kill(); time.sleep(5.5); ok("it leaves when the music ends", not V()["on"], V())

if PART == "looks":     # Only pictures, of every tab
    tones("song", [62, 440, 3000], 3000); song = play("song"); put("eqOn", True, 0); act("use", "Punchy bass"); put("vocals", 60, 0); act("sliderBoost", "bass"); put("bass", 230, 0); put("reverb", 25, 0); put("outFx", "concert hall", 0); act("saveLab", "Big room"); act("phones", "zeta"); time.sleep(.8); act("phone", "0"); act("boost", "1"); act("volume", "1.6")
    call("slosh", "page", "lab"); time.sleep(3)
    act("own", "song 1"); act("pick", "song"); act("ownSet", "song bass 60")
    for t in ("sound", "headphones", "apps", "each", "mic"): act("tab", t); time.sleep(.8); shot("tab-" + t)
    act("tab", "sound"); time.sleep(.3)
    for i, y in enumerate((480, 900, 2000)): call("probe", "act", "settings", "scroll", str(y)); time.sleep(.5); shot(f"tab-sound-{i + 1}")
    song.kill()

if PART == "voice":
    T = [100, 300, 1000, 3000, 5000]; v = speak([100, 1000, 5000]); more = [50, 960, 1040]
    plain = levels(T + more); clean = graph(); got = {}
    for fx in ("phone", "walkie-talkie", "robot", "underwater", "potato", "microwave"):
        put("micFx", fx, 1.6); h = levels(T + more); got[fx] = {k: round(h[k]) for k in h}
    p = got["phone"]; ok("phone cuts below and above", p[100] < 400 and p[5000] < p[1000] / 3 and p[1000] > 1500, p)
    p = got["walkie-talkie"]; ok("walkie-talkie crushes", p[3000] > 5 * plain[3000] + 300 and p[1000] > 5000, (p, plain[3000]))
    p = got["robot"]; ok("robot moves the pitch around", p[1000] < p[960] / 4 and p[1040] > 500, p)
    p = got["underwater"]; ok("underwater is muffled", p[5000] < 30 and p[100] > 8 * p[1000], p)
    p = got["potato"]; ok("potato hums and crushes", p[50] > 200 and p[3000] > 200, p)
    p = got["microwave"]; ok("microwave hums an octave up", p[1000] > 3000 and p[100] > 500, p)
    ok("apps hear it, and the devices stay", defaults() == before, defaults())
    put("micFx", "phone", 1.6); kids = children(); put("fxAmount", 0); h = levels(T); ok("strength 0 is the plain voice", all(near(db(h[k], plain[k]), 0, .5) for k in (100, 1000, 5000)), h); put("fxAmount", 100)
    a = levels([1000]); put("fxGain", 50); b = levels([1000]); ok("loudness works, without starting over", near(db(b[1000], a[1000]), -6, .5) and children() == kids, (a, b, kids, children())); put("fxGain", 100)
    put("micFx", "none", 1.2); h = levels(T); ok("off is the plain voice again", graph() == clean and not children() and all(near(db(h[k], plain[k]), 0, .3) for k in (100, 1000, 5000)), (graph(), h)); v.kill()

if PART == "own":
    T = [30, 100, 1000, 3000, 5000]; v = speak([100, 1000, 5000]); plain = levels(T); put("micFx", "your own", 1.6); put("fxLow", 0, 1.4)
    def hear(**new):
        for k in new: put(k, new[k], 0)
        time.sleep(1.4); return levels(T + [900, 1100])
    h = hear(); ok("all at rest is the plain voice", all(near(db(h[k], plain[k]), 0, .5) for k in (100, 1000, 5000)), (h, plain))
    h = hear(fxLow=800); ok("cut below", h[100] < 60 and h[5000] > 1700, h); h = hear(fxLow=0, fxHigh=1500); ok("cut above", h[5000] < 250 and h[100] > 1800, h)
    a = hear(fxHigh=20000, fxDrive=20, fxClip=.4); h = hear(fxClip=.1); ok("drive and limit", a[1000] > 5000 and near(db(a[1000], h[1000]), 12, 1.5), (a, h)); h = hear(fxDrive=1, fxClip=1, fxRing=100); ok("ring", h[1000] < 100 and h[900] > 700 and h[1100] > 700, h)
    h = hear(fxRing=0, fxHum=.1, fxHumHz=30); ok("hum and its pitch", near(h[30], 3277, 200), h); h = hear(fxHum=0, fxWobble=1, fxDepth=1); ok("wobble", near(h[1000], 1000, 150), h)
    kids = children(); put("fxDepth", 0); h = levels([1000]); ok("its depth goes in live", near(h[1000], 2000, 100) and children() == kids, h)
    # The microphone's own volume
    r = act("mic", ".5"); time.sleep(.5); ok("microphone volume", near(act("")["mic"], .5, .01), act("")); put("micMax", 300); act("mic", "2.5"); time.sleep(.4); ok("boost goes above 100", near(act("")["mic"], 2.5, .02), act("")); put("micMax", 100, .8); ok("and back under the highest", near(act("")["mic"], 1, .01), act(""))
    act("mic", ".6"); time.sleep(.4); put("micLock", True, .4); at = call("slosh", "get", "micLockAt"); m = str(node("real_mic"))
    sh("wpctl", "set-volume", m, "0.2"); time.sleep(.9); ok("the lock puts it back", at == "60" and near(act("")["mic"], .6, .01), (at, act("")))
    seen = []
    for i in range(20): sh("wpctl", "set-volume", m, str(.1 + i % 5 / 10)); seen.append(sh("wpctl", "get-volume", m)); time.sleep(.05)
    time.sleep(1.8); ok("and settles after an app that keeps trying", near(act("")["mic"], .6, .01), act("")); act("mic", ".8"); time.sleep(.5); ok("your own change moves the lock", call("slosh", "get", "micLockAt") == "80" and near(act("")["mic"], .8, .01)); put("micLock", False); sh("wpctl", "set-volume", m, "0.3"); time.sleep(1); ok("unlocked it stays where it is put", near(act("")["mic"], .3, .01), act("")); v.kill()

if PART == "share":
    v = speak([1000]); tones("song", [440], 2000); tones("other", [700], 2000); song, other = play("song"), play("other"); time.sleep(1); T = [440, 700, 1000]; clean = graph()
    p = levels(T); ok("nothing is shared at first", p[440] < 20 and near(p[1000], 2000, 60), p)
    put("shareApps", "song"); put("shareOn", True, 3); h = levels(T); ok("the picked app and your voice arrive, others do not", near(h[440], 2000, 100) and near(h[1000], 2000, 100) and h[700] < 20, (h, graph()))
    out = levels(T, "real_a", True); ok("you still hear the apps yourself", out[440] > 1900 and out[700] > 1900 and out[1000] < 20 and defaults() == before, out)
    kids = children(); put("shareLevel", 50); put("shareVoice", 25); h = levels(T); ok("both have a loudness", near(h[440], 1000, 60) and near(h[1000], 500, 40) and children() == kids, h); put("shareLevel", 100); put("shareVoice", 100)
    put("shareApps", "song,other", 1.5); h = levels(T); ok("two apps", h[440] > 1900 and h[700] > 1900, h); put("shareApps", "other", 1.5); h = levels(T); ok("and one taken away", h[440] < 20 and h[700] > 1900, (h, graph()))
    other.kill(); time.sleep(.7); other = play("other"); time.sleep(2); h = levels(T); ok("an app that comes back is linked again", h[700] > 1900, (h, graph()))
    put("micFx", "phone", 3); h = levels(T); ok("an effect changes only the voice", h[700] > 1900 and near(h[700], 2000, 100) and not near(h[1000], 2000, 60), h); put("micFx", "none", 3)
    h = levels(T); ok("and sharing goes on without it", h[700] > 1900 and near(h[1000], 2000, 100), h)
    r = act("app", "song .4"); time.sleep(.4); h = levels(T, "real_a", True); r = act(""); ok("a volume for each app", {a[0] for a in r["apps"]} == {"song", "other", "pw-play"} and near(next(a[2] for a in r["apps"] if a[0] == "song"), .4, .01) and h[440] < 600 and h[700] > 1900, (r["apps"], h))
    act("app", "song mute"); time.sleep(.4); h = levels(T, "real_a", True); ok("and mute", h[440] < 5 and h[700] > 1900, h); act("app", "song mute")
    put("eqOn", True, 2); ok("all of it at once", len(children()) == 2 and levels(T)[700] > 1900, children())
    os.kill(q.pid, signal.SIGKILL); q.wait(); time.sleep(.8); nothing_left("killing Slosh ends its filters"); g = graph(); h = levels(T); ok("and the sound is as before", {l for l in g if "slosh" in str(l)} == set() and near(h[1000], 2000, 60) and h[700] < 20 and defaults() == before, (g, clean, h))

if PART == "bands":     # With the pointer. The settings window is in the middle of the screen.
    call("slosh", "page", "lab"); time.sleep(2); X, Y = lambda i: 738 + 70 * i, 458
    g = lambda: act("")["gains"]; tap = "d 272 w 30 u 272 "
    mouse(f"m {X(2)} {Y} w 100 d 272 w 40 m {X(2)} {Y - 20} w 30 m {X(2)} {Y - 34} w 60 u 272 w 200"); a = g(); ok("a band drags", 5 <= a[2] <= 7 and sum(map(abs, a)) == a[2], a)
    mouse(f"m {X(7)} {Y - 34} w 60 {tap}w 600"); a = g(); ok("a click on the line sets it", 5 <= a[7] <= 7, a)
    mouse(f"m {X(2)} {Y} w 60 d 272 w 40 m {X(2)} 60 w 60 u 272 w 200"); a = g(); ok("it stops at the end", a[2] == 12, a)
    mouse(f"m {X(4)} {Y} w 60 s 1 w 60 s 1 w 60 s 1 w 200"); a = g(); down = a[4]; ok("scrolling moves it in small steps", abs(down) == 1.5, a)
    mouse(f"s -1 w 60 s -1 w 60 s -1 w 200"); ok("and back", g()[4] == 0, g()); shot("lab-bands")
    keep = g(); mouse(f"m 778 691 w 100 {tap}w 200 k 50 w 30 k 23 w 30 k 49 w 30 k 18 w 200 m 905 691 w 100 {tap}w 500"); a = act(""); ok("a preset is saved from the page", a["own"] == ["mine"] and a["preset"] == "mine", (a["own"], a["preset"])); shot("lab-saved")
    mouse(f"m {X(2)} {Y - 68} w 60 {tap}w 60 {tap}w 500"); ok("a double click puts it back to 0", g()[2] == 0 and act("")["preset"] == "", g()); act("use", "mine"); time.sleep(.3); ok("and the preset brings it back", g() == keep, g())
    call("slosh", "close"); nothing = children(); ok("nothing runs while it is off", not nothing, nothing)

if PART == "slider":    # With the pointer: Bass Boost and Bass, below the equalizer
    call("slosh", "page", "lab"); time.sleep(2); call("probe", "act", "settings", "scroll", "480"); time.sleep(.6); get = lambda k: float(call("slosh", "get", k)); BOOST, BASS = 322, 374
    def press(x, y, wait=350): mouse(f"m {x} {y} w 80 d 272 w 40 u 272 w {wait}")
    press(1233, BASS); press(1233, BASS); a = get("bass"); press(1009, BASS); ok("plus and minus go by 5", (a, get("bass")) == (10, 5), (a, get("bass")))
    mouse(f"m 1121 {BASS} w 80 d 272 w 60 " + " ".join(f"m {1121 + i} {BASS} w 25" for i in range(1, 31)) + " w 60 u 272 w 300"); a = get("bass"); ok("dragging is free of the steps", 40 < a < 65 and a % 5 != 0, a)
    mouse(f"m 1296 {BASS} w 80 d 272 w 40 u 272 w 60 d 272 w 40 u 272 w 60 d 272 w 40 u 272 w 200 k 3 w 30 k 4 w 30 k 52 w 30 k 6 w 30 k 28 w 400"); ok("any decimal can be typed", get("bass") == 23.5, get("bass")); shot("lab-slider")
    mouse(f"m 1296 {BASS} w 80 d 272 w 40 u 272 w 60 d 272 w 40 u 272 w 60 d 272 w 40 u 272 w 200 k 10 w 30 k 10 w 30 k 10 w 30 k 28 w 400"); ok("too much ends at the limit", get("bass") == 150, get("bass"))
    press(1372, BASS); press(1233, BASS); a = get("bass"); mouse(f"m 1121 {BASS} w 80 d 272 w 60 m 1300 {BASS} w 60 u 272 w 300"); ok("Boost goes further", (a, get("bass")) == (155, 400), (a, get("bass"))); press(1372, BASS); ok("and without it the value comes back", get("bass") == 150, get("bass"))
    press(974, BASS); ok("the arrow is the way back", get("bass") == 0, get("bass")); press(1009, BOOST); ok("minus stops at the end", get("bassBoost") == 0, get("bassBoost")); time.sleep(5)

if PART == "steady":    # A player with its music in a child, as browsers have it. WirePlumber pauses it when its output goes away.
    tones("song", [440], 5000, 200)
    music = ["pw-play", "-P", "{ node.name=song }", R + "/song.wav"]
    song = subprocess.Popen([sys.executable, "-c", f"import subprocess, sys; sys.argv = ['song.py', 'alpha:Song:Playing']; subprocess.Popen({music}); exec(open({HERE + '/song.py'!r}).read())"], stdin=subprocess.PIPE, stdout=open(R + "/calls", "w")); time.sleep(1.5)
    paused = lambda: open(R + "/calls").read().split("\n")[:-1]
    def during(do, seconds):
        """The longest silence in ms, and the peak, of all that is heard meanwhile"""
        f = R + "/long.raw"; p = bg("pw-record", "--raw", "--format", "f32", "--rate", "48000", "--channels", "2", "-P", "{ node.name=recorder node.autoconnect=false }", f); time.sleep(.4)
        [sh("pw-link", f"real_a:monitor_{c}", f"recorder:input_{c}") for c in ("FL", "FR")]; time.sleep(.3); do(); time.sleep(seconds); p.send_signal(signal.SIGINT); p.wait()
        d = array.array("f", open(f, "rb").read()[:os.path.getsize(f) // 8 * 8])[::2]; at = next(i for i, x in enumerate(d) if abs(x) > .01); most = run = 0
        for x in d[at:]: run = run + 1 if abs(x) < 1e-3 else 0; most = max(most, run)
        return round(most / 48, 1), round(max(map(abs, d)), 2)
    act("phones", "zeta one"); time.sleep(.5)
    for what, do, wait in (("the equalizer on", lambda: put("eqOn", True), 2.5), ("reverb", lambda: put("reverb", 40), 2.5), ("pitch", lambda: put("pitch", 3), 2.5), ("distortion", lambda: put("distortion", 100), 2.5), ("a mood", lambda: put("outFx", "radio"), 2.5), ("another mood", lambda: put("outFx", "8D"), 2.5),
        ("headphones", lambda: act("phone", "0"), 2.5), ("compare", lambda: act("plain", "1"), 1), ("compare off", lambda: act("plain", "0"), 1), ("pitch and reverb back to 0", lambda: (put("pitch", 0), put("reverb", 0)), 6),
        ("the equalizer off", lambda: put("eqOn", False), 2.5), ("everything off", lambda: act("resetLab"), 0), ("and the headphones", lambda: put("headphones", ""), 6.5)):
        was = len(paused()); gap, peak = during(do, wait); ok(f"{what}: no pause, {gap} ms of silence", paused()[was:] == [] and gap < 120, (paused()[was:], gap))
    ok("all off, it is gone", not children() and ("song", "real_a") in graph(), (children(), graph()))
    was = len(paused()); gap, peak = during(lambda: [put("pitch", n % 5 + 1 if n % 2 else 0, .1) for n in range(20)] + [put("outFx", fx, .3) for fx in ("radio", "vinyl", "8D", "underwater", "vinyl")], 4); ok(f"changing it wildly: {gap} ms at most", paused()[was:] == [] and gap < 120 and len(children()) == 1 and ("song", "slosh_eq") in graph(), (paused()[was:], gap, children(), graph()))
    put("outFx", "none"); put("pitch", 0, 0); put("eqOn", True, 6.5)
    gap, peak = during(lambda: put("distortion", 100), 2); after = during(lambda: None, 1)[1]; ok("the filter on its way out is left alone", peak < after * 1.5, (peak, after)); put("distortion", 0, 6.5)
    def quantum(): o = sh("timeout", "3", "pw-top", "-b", "-n", "2").splitlines(); return next(l.split()[2] for l in reversed(o) if l.split()[-1:] == ["real_a"])
    a = quantum(); small = play("song", "--latency", "128"); time.sleep(1); b = quantum(); small.kill(); ok("another app does not change how often the device is filled", a == b == "1024", (a, b))
    was = len(paused()); kids = children(); pid = int(kids[0].split()[0]); os.kill(pid, signal.SIGKILL); time.sleep(2.5); ok("a filter that dies comes back", children() and children() != kids and ("song", "slosh_eq") in graph(), (kids, children()))
    was = len(paused()); sh("pw-cli", "destroy", str(node("real_a"))); time.sleep(1); ok("unplugging the device still pauses", paused()[was:] == ["alpha Pause"], paused()[was:]); device("real_a", "Audio/Sink", 1000); time.sleep(2)
    was = len(paused()); gap, peak = during(lambda: os.kill(q.pid, signal.SIGKILL), 1.5); q.wait(); nothing_left("killing Slosh ends it"); ok(f"without a pause, {gap} ms of silence", paused()[was:] == [] and gap < 120 and ("song", "real_a") in graph(), (paused()[was:], gap, graph()))
    q = subprocess.Popen(["qs", "-p", D], env=env, stdout=open(S + "/mouse.txt", "w"), stderr=subprocess.STDOUT); time.sleep(5); ok("started again, it is back", ("song", "slosh_eq") in graph(), graph())
    was = len(paused()); gap, peak = during(q.terminate, 1.5); nothing_left("so does quitting"); ok(f"without a pause, {gap} ms of silence", paused()[was:] == [] and gap < 120 and ("song", "real_a") in graph(), (paused()[was:], gap, graph()))
    song.kill(); [os.kill(int(l.split()[0]), signal.SIGKILL) for l in sh("ps", "-eo", "pid,args").splitlines() if "pw-play" in l and R in l]

if PART == "page":
    tones("song", [440], 2000); song = play("song"); time.sleep(.5)
    call("slosh", "page", "lab"); time.sleep(2); shot("lab-1")
    r = act("hear", "1"); time.sleep(1.5); g = graph(); ok("hear yourself plays the microphone back", ("real_mic", "slosh_hear_in") in g and ("slosh_hear_out", "real_a") in g, g)
    call("slosh", "page", "look"); time.sleep(1); g = graph(); ok("and stops with the page", not any("slosh" in str(l) for l in g) and not children(), g); call("slosh", "page", "lab"); time.sleep(1)
    put("eqOn", True); act("use", "Rock"); time.sleep(.6); shot("lab-2")
    ok("the page knows the apps", [a[0] for a in act("")["apps"]] == ["song"], act("")["apps"])
    call("slosh", "settings"); call("slosh", "close"); time.sleep(.5)
    put("quickItems", "volume,microphone,equalizer,micfx,share"); call("slosh", "quick"); time.sleep(1.2); t = json.loads(call("probe", "tiles")); shot("lab-quick")
    ok("quick settings has the tiles", all(i in t["spots"] for i in ("equalizer", "micfx", "share", "microphone")), t["order"])
    def press(id, b=272): s = t["spots"][id]; mouse(f"m {s[0]} {s[1]} w 80 d {b} w 40 u {b} w 700")
    press("equalizer"); ok("its tile turns it off", call("slosh", "get", "eqOn") == "false"); press("equalizer"); ok("and on", call("slosh", "get", "eqOn") == "true")
    press("micfx"); e = call("slosh", "get", "micFx"); press("micfx"); ok("so does the effect's", e == '"robot"' and call("slosh", "get", "micFx") == '"none"', e)
    s = t["spots"]["volume"]; mouse(f"m {s[0] + s[2] / 2 - 21} {s[1] - s[3] / 2 + 21} w 80 d 272 w 40 u 272 w 1100"); u = json.loads(call("probe", "tiles")); shot("lab-mixer"); ok("the arrow shows the outputs and the apps", near(u["spots"]["volume"][3], 42 + 2 * 32 + 6 + 48, 2), (s, u["spots"]["volume"]))
    x, y = u["spots"]["volume"][0], u["spots"]["volume"][1] + u["spots"]["volume"][3] / 2 - 27; mouse(f"m {x} {y} w 80 d 272 w 40 u 272 w 600"); a = act("")["apps"]; ok("an app's slider works", len(a) == 1 and .3 < a[0][2] < .7, a)
    call("slosh", "close"); time.sleep(.4); call("slosh", "quick"); time.sleep(1); t = json.loads(call("probe", "tiles")); press("equalizer", 273); ok("a right click opens the page", call("probe", "page") == "lab" and st()["sheet"] == "", call("probe", "page"))
    put("eqOn", False); put("micFx", "none"); call("slosh", "close"); time.sleep(5.5); nothing_left("closed and off, nothing runs")
    ok("and no apps are followed", act("")["apps"] == [], act("")["apps"])
    server[1].kill(); server[0].kill(); time.sleep(.5); put("eqOn", True, 6); ok("without PipeWire it gives up and says so", act("")["problem"] != "" and act("")["running"][0] is False, act(""))
print("     ", [l.strip()[:200] for l in open(S + "/mouse.txt") if re.search("pipewire", l, re.I)][:4])
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon", l, re.I)}); ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill(); q.wait(); time.sleep(.6); nothing_left("ending Slosh leaves nothing behind")
for p in server: p.kill()
sys.exit(bool(failures))
