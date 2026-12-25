"""Audio Lab on a sound server of its own, where nothing can be heard. Only through nested.sh:
tests/nested.sh 1 "python3 $PWD/tests/lab.py eq|voice|own|share|page|bands"
"""
import json, math, os, re, signal, struct, subprocess, sys, time, wave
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
def db(a, b): return round(20 * math.log10(max(a, .01) / max(b, .01)), 2)
def graph():
    d = json.loads(sh("pw-dump")); n = {o["id"]: o["info"]["props"].get("node.name") for o in d if o["type"].endswith(":Node")}
    return sorted({(n.get(o["info"]["output-node-id"]), n.get(o["info"]["input-node-id"])) for o in d if o["type"].endswith(":Link")})
def defaults(): return sorted(re.findall(r"key:'(default\.audio\.\w+)' value:'(.*?)'", sh("pw-metadata", "-n", "default")))
def children(): return [l for l in sh("ps", "-eo", "pid,args").splitlines() if R in l and re.search(r"pipewire -c|pw-loopback", l) and "ps -eo" not in l] + [l for l in sh("ps", "-eo", "pid,args").splitlines() if "slosh_hear_in" in l and open(f"/proc/{l.split()[0]}/cgroup").read() == open("/proc/self/cgroup").read()]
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
    want = [6, 0, -6, 0, 0, 9, 0, 0, -9, 0]; put("eqSafe", False); put("eqGains", ",".join(map(str, want))); put("eqOn", True, 2)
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
    put("eqSafe", True); h = heard(); c = curve(want, 1.41); d = [h[k] - c[k] for k in BANDS]; ok("safe turns it all down by the loudest point", near(max(d), min(d), .7) and -10.5 < d[0] < -8.5, (h, d))
    act("band", "5 0"); act("band", "0 0"); time.sleep(.4); h = heard(); c = curve([0, 0, -6, 0, 0, 0, 0, 0, -9, 0], 1.41); ok("one band moves alone", same(h, c), (h, c))
    act("use", "Bass"); a = act("save", "My bass=;"); act("use", "Flat"); f = act("")["preset"]; act("use", "My bass"); r = act(""); ok("presets can be saved and used", a == "My bass" and f == "Flat" and r["preset"] == "My bass" and r["gains"][:4] == [6, 5, 4, 2], (a, f, r)); act("forget", "My bass"); ok("and deleted", act("")["own"] == [])
    ok("none of that started it over", children() == kids, (kids, children()))
    put("eqFreqs", "60, 1000, 12000", 2); act("use", "Treble"); r = act(""); ok("presets fit other bands", r["gains"] == [0, 1, 5.5] and r["preset"] == "Treble", r)
    put("eqSafe", False); put("eqGains", "0,12,0", 1); h = heard(); ok("and those bands work", near(h[1000], 12, .5) and near(h[62], 0, .5), h)
    sh("wpctl", "set-default", str(node("real_b"))); time.sleep(1); g = graph(); ok("it follows to another output", ("slosh_eq_out", "real_b") in g and ("song", "slosh_eq") in g, g); sh("wpctl", "set-default", str(node("real_a"))); time.sleep(.6)
    ok("Slosh hides it from the outputs", sorted(act("")["sinks"]) == ["real_a", "real_b"], act("")["sinks"])
    put("eqOn", False, 1.2); g = graph(); ok("off is exactly as before", g == clean and not children(), (g, clean, children())); song.kill()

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
    call("slosh", "page", "lab"); time.sleep(2); X, Y = lambda i: 738 + 70 * i, 414
    g = lambda: act("")["gains"]; tap = "d 272 w 30 u 272 "
    mouse(f"m {X(2)} {Y} w 100 d 272 w 40 m {X(2)} {Y - 20} w 30 m {X(2)} {Y - 34} w 60 u 272 w 200"); a = g(); ok("a band drags", 5 <= a[2] <= 7 and sum(map(abs, a)) == a[2], a)
    mouse(f"m {X(7)} {Y - 34} w 60 {tap}w 600"); a = g(); ok("a click on the line sets it", 5 <= a[7] <= 7, a)
    mouse(f"m {X(2)} {Y} w 60 d 272 w 40 m {X(2)} 60 w 60 u 272 w 200"); a = g(); ok("it stops at the end", a[2] == 12, a)
    mouse(f"m {X(4)} {Y} w 60 s 1 w 60 s 1 w 60 s 1 w 200"); a = g(); down = a[4]; ok("scrolling moves it in small steps", abs(down) == 1.5, a)
    mouse(f"s -1 w 60 s -1 w 60 s -1 w 200"); ok("and back", g()[4] == 0, g()); shot("lab-bands")
    keep = g(); mouse(f"m 778 611 w 100 {tap}w 200 k 50 w 30 k 23 w 30 k 49 w 30 k 18 w 200 m 893 611 w 100 {tap}w 500"); a = act(""); ok("a preset is saved from the page", a["own"] == ["mine"] and a["preset"] == "mine", (a["own"], a["preset"])); shot("lab-saved")
    mouse(f"m {X(2)} {Y - 68} w 60 {tap}w 60 {tap}w 500"); ok("a double click puts it back to 0", g()[2] == 0 and act("")["preset"] == "", g()); act("use", "mine"); time.sleep(.3); ok("and the preset brings it back", g() == keep, g())
    call("slosh", "close"); nothing = children(); ok("nothing runs while it is off", not nothing, nothing)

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
    s = t["spots"]["volume"]; mouse(f"m {s[0] + s[2] / 2 - 21} {s[1]} w 80 d 272 w 40 u 272 w 1100"); u = json.loads(call("probe", "tiles")); shot("lab-mixer"); ok("the arrow shows the outputs and the apps", near(u["spots"]["volume"][3], 42 + 2 * 32 + 6 + 48, 2), (s, u["spots"]["volume"]))
    x, y = u["spots"]["volume"][0], u["spots"]["volume"][1] + u["spots"]["volume"][3] / 2 - 27; mouse(f"m {x} {y} w 80 d 272 w 40 u 272 w 600"); a = act("")["apps"]; ok("an app's slider works", len(a) == 1 and .3 < a[0][2] < .7, a)
    call("slosh", "close"); time.sleep(.4); call("slosh", "quick"); time.sleep(1); t = json.loads(call("probe", "tiles")); press("equalizer", 273); ok("a right click opens the page", call("probe", "page") == "lab" and st()["sheet"] == "", call("probe", "page"))
    put("eqOn", False); put("micFx", "none"); call("slosh", "close"); time.sleep(1.5); nothing_left("closed and off, nothing runs")
    ok("and no apps are followed", act("")["apps"] == [], act("")["apps"])
    server[1].kill(); server[0].kill(); time.sleep(.5); put("eqOn", True, 6); ok("without PipeWire it gives up and says so", act("")["problem"] != "" and act("")["running"][0] is False, act(""))
print("     ", [l.strip()[:200] for l in open(S + "/mouse.txt") if re.search("pipewire", l, re.I)][:4])
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon", l, re.I)}); ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill(); q.wait(); time.sleep(.6); nothing_left("ending Slosh leaves nothing behind")
for p in server: p.kill()
sys.exit(bool(failures))
