"""Sharing a look as a code, and the bar melting into it. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/share.py"
"""
import base64, os, re
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def get(k): return json.loads(call("slosh", "get", k))
def put(k, v): call("slosh", "set", k, json.dumps(v))
def code(d): return "slosh:" + base64.b64encode(json.dumps(d).encode()).decode()
def read(t): return json.loads(call("probe", "shared", t) or "null")
ok("a fresh look is empty", read(call("probe", "code")) == {})
put("accent", "#ff7a3c"); put("bounce", 70); put("dateFormat", "d. MMMM 'ü'"); put("weatherPlace", "Springfield"); put("pinned", "firefox"); put("startIcon", "/home/me/a.png"); put("wallDir", "/home/me/w"); put("snap", False)
put("layout", {"start": [["start"], ["custom:mine"]], "center": [["tasks", "custom:mine"]], "end": [["clock"]]}); time.sleep(.5)
c = call("probe", "code"); l = read(c); print(len(c), "letters")
ok("a look keeps colors, motion and words", l["accent"] == "#ff7a3c" and l["bounce"] == 70 and l["dateFormat"] == "d. MMMM 'ü'", l)
ok("and nothing private", set(l) == {"accent", "bounce", "dateFormat", "layout"}, l)
ok("nor custom modules", l["layout"] == {"start": [["start"]], "center": [["tasks"]], "end": [["clock"]]}, l["layout"])
ok("it may be broken into lines, with words around it", read("here: " + c[:30] + "\n  " + c[30:]) == l)
ok("what is no look is refused", all(read(x) is None for x in ("", "hello", "slosh:", "slosh:AAAA", c[:-9], code([1]), code("x"))), [read(x) for x in ("hello", "slosh:AAAA", c[:-9], code([1]))])
bad = read(code({"accent": "red", "bounce": 9999, "actions": {"start": {"left": "command:rm"}}, "custom": [{"name": "x", "run": "rm"}], "monitorApp": "rm", "layout": {"start": [["custom:x"]]}, "animations": False}))
ok("a bad one brings only what is valid", set(bad) <= {"bounce", "layout"} and bad["bounce"] == 90 and "custom" not in json.dumps(bad), bad)
# The melt
new = {"pillColor": "#10201e", "blobColor": "#1d4a43", "accent": "#00d1a4", "thickness": 52, "layout": {"start": [["start"], ["search"]], "center": [["clock"]], "end": [["quick"]]}}
def melt(d): call("probe", "melt", code(d))
melt(new); time.sleep(.45); shot("melt-1"); m = float(call("probe", "melted")); ok("it melts before it changes", 0 < m and get("accent") == "#ff7a3c", m)
time.sleep(.6); shot("melt-2"); time.sleep(.5); shot("melt-3"); time.sleep(2.4); shot("melt-4")
ok("then it is the new look", get("accent") == "#00d1a4" and get("thickness") == 52 and get("bounce") == 45, (get("accent"), get("bounce")))
ok("with everything else left alone", get("weatherPlace") == "Springfield" and get("startIcon") == "/home/me/a.png" and get("pinned") == "firefox")
s = st(); ok("the pills are back and at rest", float(call("probe", "melted")) == 0 and not s["moving"] and sum(p["shown"] for p in s["pills"]) == 4, s)
for e in ("top", "left", "right", "bottom"):
    melt(dict(new, edge=e)); time.sleep(1.5); shot("melt-" + e); time.sleep(2.2); s = st(); ok("onto the edge: " + e, get("edge") == e and not s["moving"] and s["bars"] == 1, s)
put("animations", False); melt({"accent": "#123456"}); time.sleep(.3); ok("at once without animations", get("accent") == "#123456" and get("animations") is False and float(call("probe", "melted")) == 0)
put("animations", True); call("slosh", "page", "profiles"); time.sleep(1.5); call("probe", "paste", code(new)); time.sleep(1); shot("melt-page")
ok("a pasted code changes nothing yet", get("accent") == "#123456" and call("probe", "button", "Bring back my old look") == "false")
ok("the button melts into it", call("probe", "button", "Melt into it") == "true"); time.sleep(3.2); ok("and it is worn", get("accent") == "#00d1a4", get("accent"))
ok("the old look comes back", call("probe", "button", "Bring back my old look") == "true"); time.sleep(3.2); ok("as it was", get("accent") == "#123456" and get("thickness") == 44, (get("accent"), get("thickness")))
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|pixmap|Could not load icon", l, re.I)}); ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
