"""The quick settings popup. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/quick.py [basics|edit|rough]"
"""
import os, re, random
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def click(x, y, wait=450, b=272): mouse(f"m {x} {y} w 60 d {b} w 40 u {b} w {wait}")
def drag(a, b, wait=600): mouse(f"m {a[0]} {a[1]} w 80 d 272 w 40 " + " ".join(f"m {a[0]+(b[0]-a[0])*i/12} {a[1]+(b[1]-a[1])*i/12} w 22" for i in range(1, 13)) + f" w 60 u 272 w {wait}")
def look(): return json.loads(call("probe", "tiles"))
def get(k): return json.loads(call("slosh", "get", k))
def put(k, v): call("slosh", "set", k, json.dumps(v))
def tap(id, **k): s = look()["spots"][id]; click(s[0], s[1], **k)
def foot(t, back): return t["x"] + t["w"] - 16 - back * 38, t["y"] - 12 + t["tall"] - 24        # 0 is plus, 1 is settings
def button(): return json.loads(call("probe", "where", "Quick settings"))
PART = sys.argv[1] if len(sys.argv) > 1 else ""
time.sleep(1); at = button()
if PART in ("", "basics"):
    ok("the speaker is off the bar", json.loads(call("probe", "where", "sound") or "null") is None and "volume" not in call("probe", "places"), call("probe", "places"))
    click(at, Y, 1200); s = st(); ok("the button opens it, with the blob there", s["sheet"] == "quick" and s["aimed"]["a"] <= at <= s["aimed"]["b"], (s["sheet"], s["aimed"])); shot("q-open")
    t = look(); ok("nothing this PC lacks is shown", all(i in t["spots"] for i in t["order"]) and "volume" in t["order"], t["order"])
    tap("quiet"); ok("do not disturb turns on", get("noticeQuiet") and look()["spots"]["quiet"][4], look()["spots"]["quiet"]); tap("quiet"); ok("and off", not get("noticeQuiet"))
    idle = lambda: json.loads(call("probe", "idle"))
    time.sleep(2); ok("KWin goes idle by itself", idle())
    tap("awake"); time.sleep(2.2); ok("keep awake turns on, and KWin stays awake", look()["awake"] and not idle(), (look()["awake"], idle()))
    tap("awake"); time.sleep(2.2); ok("and off, and it goes idle again", not look()["awake"] and idle(), (look()["awake"], idle()))
    tap("night", wait=2500); n = look()["night"]
    kw = json.loads(subprocess.run(["busctl", "--user", "--json=short", "get-property", "org.kde.KWin.NightLight", "/org/kde/KWin/NightLight", "org.kde.KWin.NightLight", "enabled"], capture_output=True, text=True).stdout)["data"]
    ok("night light really turns on in KWin", n["enabled"] and kw, (n, kw)); tap("night", wait=2500); ok("and off", not look()["night"]["enabled"], look()["night"])
    tap("power"); ok("power mode asks for the next one", any(r.startswith("profile") for r in look()["ran"]), look()["ran"])
    call("slosh", "close"); time.sleep(.4); call("slosh", "quick"); time.sleep(.9); t2 = look(); ok("a command opens it above its button too", abs(t2["x"] - t["x"]) < 2, (t["x"], t2["x"]))
if PART in ("", "edit"):
    if st()["sheet"] != "quick": click(at, Y, 1000)
    # Editing
    click(*foot(look(), 0), 900); t = look(); ok("the plus button turns on editing", t["editing"] and "vibrance" in t["spare"], t["spare"]); shot("q-edit")
    before = t["order"]; tap("quiet"); ok("tiles do nothing while editing", not get("noticeQuiet"))
    s = t["spots"]["night"]; click(s[0] + s[2] / 2 - 7, s[1] - s[3] / 2 + 7, 900); t = look(); ok("minus removes one", "night" not in t["order"] and "night" in t["spare"], t["order"])
    bx, by = t["x"] + 60, t["y"] + max(s[1] + s[3] / 2 for s in t["spots"].values()) - t["y"] + 8 + 4 + 15 + 8 + 15
    click(bx, by, 900); t2 = look(); ok("a name under Add puts it back in", len(t2["order"]) == len(t["order"]) + 1 and t2["order"][-1] == t["spare"][0], (t["spare"], t2["order"]))
    t = look(); a, b = t["order"][-1], next(i for i in t["order"] if t["spots"][i][3] == 54); drag(t["spots"][a][:2], t["spots"][b][:2]); t3 = look()
    ok("dragging reorders", t3["order"].index(a) == t["order"].index(b) and t3["saved"] == t3["order"], (a, b, t["order"], t3["order"])); shot("q-dragged")
    time.sleep(.6); saved = json.load(open(S + "/cfg/config.json"))["values"]["quickItems"].split(","); ok("the order is saved, with what this PC lacks still in it", [i for i in saved if i in t3["order"]] == t3["order"] and "brightness" in saved, saved)
    click(*foot(look(), 0), 700); ok("the check mark ends editing", not look()["editing"])
    # Sliders, on vibrance as it needs no hardware here
    put("quickItems", "volume,vibrance,network,quiet,awake,microphone,lock"); time.sleep(.8); t = look(); v = t["spots"]["vibrance"]; left = v[0] - v[2] / 2 + 21; run = v[2] - 42
    drag((v[0], v[1]), (left + run * .8, v[1])); ok("dragging a slider sets it", abs(get("vibrance") - 80) <= 1, get("vibrance")); shot("q-slider")
    drag((left + run * .8, v[1]), (left - 300, v[1] - 200)); ok("past its end stops at the end", get("vibrance") == 0, get("vibrance"))
    click(left + run, v[1]); ok("a click jumps there", get("vibrance") == 100, get("vibrance")); click(left, v[1]); ok("its icon goes back to normal", get("vibrance") == 50, get("vibrance"))
    mouse(f"m {v[0]} {v[1]} w 50 s 15 w 60 s 15 w 60 s 15 w 60 s 15 w 300"); ok("scrolling changes it", get("vibrance") != 50, get("vibrance"))
    for v in ("number", "none", "name and number"): put("sliderPills", v); time.sleep(.3); ok(f"pills on sliders: {v}", get("sliderPills") == v and look()["order"]); shot("q-pills-" + v.split()[0] + str(len(v)))
    put("quickItems", ""); time.sleep(.6); t = look(); ok("it can be empty", t["order"] == [], t["order"]); shot("q-empty"); click(*foot(t, 0), 800); ok("and filled again", len(look()["spare"]) > 5, look()["spare"])
    put("quickItems", "nope,,volume,volume, quiet ,network,awake,☃"); time.sleep(.5); ok("junk in the list does no harm", look()["order"] == ["volume", "quiet", "network", "awake"], look()["order"])
    call("slosh", "close"); time.sleep(.5)
if PART in ("", "rough"):
    # Rough handling
    rnd = random.Random(3)
    for wait in (0, 40, 90): mouse(" ".join(f"m {at} {Y} d 272 w 12 u 272 w {wait}" for _ in range(15)) + " w 400")
    call("slosh", "close"); time.sleep(.4); click(at, Y, 900); click(*foot(look(), 0), 600)
    for _ in range(25):
        t = look(); ids = list(t["spots"])
        if len(ids) > 1 and rnd.random() < .6: a, b = rnd.sample(ids, 2); drag(t["spots"][a][:2], t["spots"][b][:2], 0)
        elif len(ids) > 2: s = t["spots"][rnd.choice(ids)]; click(s[0] + s[2] / 2 - 7, s[1] - s[3] / 2 + 7, 0)
        elif t["spare"]: put("quickItems", ",".join(t["order"] + t["spare"][:4]))
    time.sleep(.6); t = look(); ok("25 fast edits leave it in order", t["order"] == t["saved"] and len(set(t["order"])) == len(t["order"]) and q.poll() is None, t)
    a = t["order"][0]; s = t["spots"][a]; mouse(f"m {s[0]} {s[1]} w 40 d 272 w 30 m {s[0]+30} {s[1]+20} w 30 m {s[0]+60} {s[1]+40} w 30"); call("slosh", "close"); mouse("u 272 w 500"); ok("closing it in the middle of a drag", look()["order"] == look()["saved"] and st()["sheet"] == "", look()["order"])
    put("quickItems", "volume,vibrance,network,quiet,awake,power"); 
    for e in ("top", "left", "right"):
        put("edge", e); time.sleep(1.2); m = button(); x, y = (m, 30) if e == "top" else (30, m) if e == "left" else (1890, m)
        click(x, y, 1000); t = look(); s = st(); ok(f"works on the {e} edge", s["sheet"] == "quick" and t["x"] > 0 and t["x"] + t["w"] < 1920 and t["y"] > 0 and t["y"] + t["tall"] < 1085 and s["aimed"]["a"] <= m <= s["aimed"]["b"], (s["sheet"], t["x"], t["y"], t["tall"], s["aimed"], m)); shot("q-" + e)
        tap("quiet"); ok("  and its tiles do too", get("noticeQuiet")); tap("quiet"); call("slosh", "close"); time.sleep(.4)
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon|org.bluez", l, re.I)})
ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
