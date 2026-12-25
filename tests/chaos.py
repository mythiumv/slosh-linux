"""Everything at once: search, tray, players, settings and many pins. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/chaos.py [search|tray|rest|pins]"
"""
import os, re, random
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-m", "-o", f"{SHOT}/{n}.png"], capture_output=True)
KEYS = dict(zip("qwertyuiop", range(16, 26))) | dict(zip("asdfghjkl", range(30, 39))) | dict(zip("zxcvbnm", range(44, 51)))
def recorded(): return json.loads(call("probe", "recorded"))
def where(tip): return json.loads(call("probe", "where", tip) or "null")
def media(): return json.loads(call("probe", "media"))
def res(): return json.loads(call("probe", "results"))
def click(x, y, wait=0): mouse(f"m {x} {y} w 8 d 272 w 12 u 272 w {wait}")
def sound(name):
    """At rest, nothing overlapping, the blob where it belongs and the apps next to the search bar"""
    for _ in range(40):
        s = st()
        if not s["moving"] and not s["flying"]: break
        time.sleep(.1)
    bad = [] if not s["moving"] else ["still moving"]
    shown = sorted((p for p in s["pills"] if p["shown"]), key=lambda p: p["start"])
    for p in shown:
        if abs(p["a"] - p["start"]) > 1 or abs(p["b"] - p["start"] - p["length"]) > 1: bad.append(("pill off", p))
    for p, n in zip(shown, shown[1:]):
        if p["start"] + p["length"] > n["start"] + 1: bad.append(("overlap", p["start"] + p["length"], n["start"]))
    if s["aimed"] and not s["aimed"].get("gone") and (abs(s["bl"] - s["aimed"]["a"]) > 1 or abs(s["br"] - s["aimed"]["b"]) > 1): bad.append(("blob off", s["bl"], s["br"], s["aimed"]))
    call("probe", "record"); time.sleep(.15); f = recorded()
    if f and f[-1]["apps"] and abs(f[-1]["apps"][0] - f[-1]["search"] - 8) > 1: bad.append(("apps off", f[-1]["apps"][0], f[-1]["search"]))
    ok(name, not bad and q.poll() is None, bad)
log = open(S + "/tray.txt", "w")
icons = subprocess.Popen(["qml6", "--apptype", "widget", D + "/tests/tray.qml"], env=dict(env, QT_QPA_PLATFORM="wayland"), stdout=log, stderr=log)
band = subprocess.Popen([sys.executable, D + "/tests/song.py", "alpha:Song A:Paused:60", "beta:A much longer song title than the others:Playing:60"], stdin=subprocess.PIPE, stdout=open(S + "/song.txt", "w"), text=True, bufsize=1); time.sleep(3)
pill = [p for p in st()["pills"] if p["side"] == "start"][1]; x = pill["start"] + 90; arrow = where("Hidden icons")
PART = sys.argv[1] if len(sys.argv) > 1 else ""
def part(name): return PART in ("", name)
rnd = random.Random(4)
# Search
if part("search"):
    for wait in (0, 40, 90, 160, 300):
        for _ in range(12): click(x, Y, wait); click(1500, 300, wait)
        call("slosh", "close"); sound(f"search opened and closed 12 times, {wait} ms apart")
    for wait in (0, 30, 80, 150, 400):
        mouse(f"m {x} {Y} w 40 d 272 w 15 u 272 w {wait} " + " ".join(f"k {KEYS[c]} w 12" for c in "firefox") + " w 500")
        r = res(); ok(f"typing {wait} ms after the click loses nothing", r["query"] == "firefox", r["query"]); call("slosh", "close"); time.sleep(.5)
    sound("after typing")
# Tray
if part("tray"):
    for wait in (0, 40, 90, 160, 300):
        for _ in range(12): click(arrow, Y, wait)
        time.sleep(.4); s = st(); # Faster than a hand, a click can land on a popup that is already closing
        ok(f"tray clicked 12 times, {wait} ms apart", s["sheet"] == "" or wait < 90 and s["sheet"] == "tray", s["sheet"]); call("slosh", "close"); time.sleep(.3); sound("  and after that")
    for _ in range(12): click(arrow, Y, 60); click(x, Y, 60); click(1500, 300, 60)
    call("slosh", "close"); sound("tray and search in turns")
    click(arrow, Y, 900); s = st(); ok("the blob is at the arrow", s["sheet"] == "tray" and s["aimed"]["a"] <= arrow <= s["aimed"]["b"], (s["sheet"], s["aimed"])); call("slosh", "close"); time.sleep(.5)
# Songs and players while everything moves
if part("rest"):
    for i in range(60):
        k = rnd.randrange(6)
        if k < 2: band.stdin.write(f'{rnd.choice(["alpha", "beta"])} PlaybackStatus "{rnd.choice(["Playing", "Paused"])}"\n')
        elif k == 2: call("probe", "fire", "media", rnd.choice(["middle", "middle", "left"]))
        elif k == 3: click(x, Y, 30)
        elif k == 4: click(arrow, Y, 30)
        else:
            for n, at in json.loads(call("probe", "buttons")):
                if n == "next song": click(at, Y, 20)
    call("slosh", "close"); time.sleep(1.8); sound("songs and players change while everything moves")
    was = media(); call("probe", "fire", "media", "middle"); time.sleep(.5); now = media(); ok("the button still works after that", was["name"] == now["name"] and was["playing"] != now["playing"], (was, now))
    # Settings
    ORDER = "look motion layout bar apps media lab stats tasks clock system quick switcher keys clips actions custom profiles".split()
    call("slosh", "settings"); time.sleep(1.5)
    for name, way in (("down", ORDER), ("up", ORDER[::-1]), ("in any order", [rnd.choice(ORDER) for _ in range(30)])):
        call("probe", "record")
        for p in way: call("slosh", "page", p)
        time.sleep(1); f = recorded(); goal = 0 + ORDER.index(way[-1]) * 36; m = f[-1]["menu"]; dt = max(b["t"] - a["t"] for a, b in zip(f, f[1:]))
        low, high = min(s["menu"][0] for s in f), max(sum(s["menu"]) for s in f)
        ok(f"settings pages {name}", abs(m[0] - goal) < 1 and abs(m[1] - 34) < 1 and low > -10 and high < 17 * 36 + 44 and dt < 60, (m, goal, low, high, dt))
    call("slosh", "close")
# Pins
if part("pins"):
    apps = sorted({f[:-8] for d in ("/usr/share/applications",) for f in os.listdir(d) if f.endswith(".desktop") and "NoDisplay=true" not in open(d + "/" + f, errors="replace").read()})
    for n in (10, 20, 40):
        call("slosh", "set", "pinned", json.dumps(",".join(apps[:n]))); time.sleep(1.5); shot(f"c-pins{n}"); sound(f"{min(n, len(apps))} pinned apps")
        click(x, Y, 900); shot(f"c-pins{n}-search"); sound("  and search open"); call("slosh", "close"); time.sleep(.5)
    call("slosh", "set", "appTitles", "true"); time.sleep(1); shot("c-titles"); sound("  with window titles"); call("slosh", "set", "appTitles", "false")
    for n in range(8): call("slosh", "set", "pinned", json.dumps(",".join(apps[:rnd.randrange(1, 14)]))); click(x, Y)
    call("slosh", "close"); call("slosh", "set", "pinned", '"firefox,org.kde.dolphin"'); time.sleep(1); sound("pins changed while search opens")
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon|Unable to create pixmap for tray icon", l, re.I)})
ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill(); icons.kill(); band.kill()
sys.exit(bool(failures))
