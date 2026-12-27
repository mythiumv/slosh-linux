"""The settings window: its pages, More, search and links. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/settings.py pages [1|2]|use"
"""
import os, re
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
PART = sys.argv[1] if len(sys.argv) > 1 else ""
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-a", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def look(): return json.loads(call("probe", "part", "settings"))
def act(what, value="", wait=.25): call("probe", "act", "settings", what, value); time.sleep(wait)
def put(k, v, wait=.25): call("slosh", "set", k, json.dumps(v)); time.sleep(wait)
def page(p, wait=.35): call("slosh", "page", p); time.sleep(wait)
def rows(l=None): return {r["key"]: r for g in (l or look())["groups"] for r in g["rows"]}
def group(id): return next((g for g in look()["groups"] if g["id"] == id), None)
time.sleep(1); page("look", 1.5)
if PART in ("", "pages"):
    out = subprocess.run(["timeout", "15", "qml6", D + "/tests/schema_check.qml"], env=dict(env, QT_QPA_PLATFORM="offscreen"), capture_output=True, text=True); said = out.stdout + out.stderr
    ok("the list of settings is sound", "FAIL" not in said and out.returncode == 0 and said.count("ok  ") > 10, said[-600:])
    source = open(D + "/core/schema.js").read(); drawn = set(re.findall(r'drawn\(\w+\("(\w+)"', source))
    needy = set(" ".join(re.findall(r'^need\("([^"]+)"', source, re.M)).split()); half = sys.argv[2] if len(sys.argv) > 2 else ""
    mine = ORDER[:9] if half == "1" else ORDER[9:] if half == "2" else ORDER
    seen = set()
    for p in mine:
        page(p); l = look(); few = rows(l); shot("set-" + p)
        ok(f"{p} opens, with {len(few)} rows", l["page"] == p and len(few) <= 10, (l["page"], len(few)))
        for tab in ("sound", "headphones", "apps", "mic") if p == "lab" else ("",):
            if tab: call("probe", "act", "lab", "tab", tab); time.sleep(.3)
            for g in look()["groups"]:
                if g["hidden"]: act("turn", g["id"], .05)
            time.sleep(.3); seen |= set(rows())
        if p == "lab": call("probe", "act", "lab", "tab", "sound")
    where = {}
    for m in re.finditer(r'^add\("(\w+)", "[^"]+", \[(.*?)^\]\);', source, re.M | re.S):
        for k in re.findall(r'(?:key: |(?:int|real|bool|color|choice|text)\()"(\w+)"', m[2]): where[k] = m[1]
    lost = {k for k in where if where[k] in mine} - drawn - seen
    ok("all are there, but for those that do nothing yet", len(seen) > 40 and lost <= needy, lost - needy)
    act("find", ""); page("lab"); page("nope"); ok("a page that does not exist changes nothing", look()["page"] == "lab", look()["page"])
if PART in ("", "use"):
    # More
    g = group("look/Pills"); n = g["hidden"]; ok("a group hides its rarer settings", n > 0 and "sheen" not in rows(), g)
    act("turn", "look/Pills", 1.2); b = group("look/Pills"); ok("More brings them", len(b["rows"]) == len(g["rows"]) + n and b["height"] > g["height"] + 100, (g, b)); shot("set-more")
    act("turn", "look/Pills", 1.2); ok("Less takes them back", group("look/Pills") == g, (g, group("look/Pills")))
    put("sheen", .5); g = group("look/Pills"); ok("a changed one stays while closed", any(r["key"] == "sheen" for r in g["rows"]) and g["hidden"] == n - 1, g)
    put("pillColor2", "#ff0000"); ok("a changed one without effect is dim", rows()["pillColor2"]["dim"], rows()); shot("set-changed")
    put("pillGradient", True); ok("and lights up", not rows()["pillColor2"]["dim"], rows())
    # A slider that passes its default keeps its row, and stays in your hand
    put("glow", 12); time.sleep(.5); l = look(); r = rows(l)["glow"]
    def box():
        def bus(*a): return json.loads(subprocess.run(["busctl", "--user", "--json=short", "call", "org.kde.KWin", *a], capture_output=True, text=True).stdout or "{}")
        for m in bus("/WindowsRunner", "org.kde.krunner1", "Match", "s", "Slosh settings")["data"][0]:
            i = bus("/KWin", "org.kde.KWin", "getWindowInfo", "s", m[0].split("_", 1)[1])["data"][0]
            if i["caption"]["data"] == "Slosh settings": return [round(i[k]["data"]) for k in ("x", "y", "width", "height")]
    x, y, wide, tall = box(); at = y + r["y"] + 22; left = x + 228 + (wide - 256) - 18 - 290
    ok("the row is on screen", 60 < r["y"] < tall - 40, r)
    mouse(f"m {left + 105} {at} w 80 d 272 w 60 m {left + 60} {at} w 60 m {left - 20} {at} w 300"); zero = call("slosh", "get", "glow"); there = "glow" in rows()
    mouse(f"m {left + 60} {at} w 60 m {left + 150} {at} w 60 u 272 w 300"); ok("a drag through the default goes on", zero == "0" and there and int(call("slosh", "get", "glow")) > 12, (zero, there, call("slosh", "get", "glow")))
    # The list
    mouse(f"m {x + 80} {y + 102 + spot('layout')[0] - 40 + 6 + len(PAGES[0]) * 34 + 18} w 80 d 272 w 40 u 272 w 900"); ok("a category opens its first page", look()["page"] == "layout", look()["page"])
    mouse(f"m {x + 80} {y + 102 + spot('apps')[0] + 16} w 80 d 272 w 40 u 272 w 700"); ok("and its pages are under it", look()["page"] == "apps", look()["page"])
    # The blob: rests on the open page, goes where you point, and comes back
    top = y + 102; rest = look()["blob"]; ok("the blob rests on the open page", rest == [*spot("apps")], rest)
    mouse(f"m {x + 80} {top + spot('bar')[0] + 16} w 500"); ok("it goes to the page you point at", look()["blob"] == [*spot("bar")], look()["blob"]); shot("set-blob")
    mouse(f"m {x + 80} {top + 18} w 500"); ok("and to a category", look()["blob"] == [0, 36], look()["blob"])
    mouse(f"m {x + 600} {y + 400} w 500"); ok("and goes home when you leave", look()["blob"] == rest, look()["blob"])
    # Search
    act("find", "glow strength", .5); l = look(); shot("set-find"); ok("a result says where it is", [g["title"] for g in l["groups"]] == ["Appearance › Look › Pills"], l["groups"])
    act("follow", "look/Pills", .8); l = look(); ok("and leads there", l["page"] == "look" and l["query"] == "" and "glowOpacity" in rows(l), l)
    act("turn", "look/Pills", 1); act("find", "row", .5); l = look(); ok("results start at the top", l["scroll"] == 0 and len(rows(l)) > 5, l["scroll"]); shot("set-find-many"); act("find", "")
    call("slosh", "close"); call("slosh", "settings"); time.sleep(.4); call("slosh", "search"); time.sleep(.6); call("probe", "type", "blob stretch"); time.sleep(.4); mouse("k 28 w 30 w 1200"); l = look(); r = rows(l).get("blobThin")
    ok("the search on the bar leads to the setting, even behind More", l["page"] == "motion" and r and 48 < r["y"] < tall - 30, (l["page"], r))
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon", l, re.I)})
ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
