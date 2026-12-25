"""Types into the search bar with a virtual keyboard. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/search.py"
"""
import os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
KEYS = dict(zip("qwertyuiop", range(16, 26))) | dict(zip("asdfghjkl", range(30, 39))) | dict(zip("zxcvbnm", range(44, 51))) | dict(zip("1234567890", range(2, 12))) | {" ": 57, "-": 12}
ENTER, ESC, DOWN, UP = 28, 1, 108, 103
def keys(*c): mouse(" ".join(f"k {x} w 25" for x in c) + " w 500")
def typed(s): keys(*(KEYS[c] for c in s))
def res(): return json.loads(call("probe", "results"))
def click(x, y): mouse(f"m {x} {y} w 300 d 272 w 60 u 272 w 700")
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-m", "-o", f"{SHOT}/{n}.png"], capture_output=True)
pill = [p for p in st()["pills"] if p["side"] == "start"][1]
x = pill["start"] + 90
shot("s-rest"); before = pill["length"]
click(x, Y); s = st()
ok("a click opens search", s["sheet"] == "search", s["sheet"])
typed("firefox"); r = res(); shot("s-typed")
ok("typing reaches the search bar", r["query"] == "firefox", r)
ok("finds an app first", r["list"] and r["list"][0][0] == "Firefox", r["list"])
now = [p for p in st()["pills"] if p["side"] == "start"][1]["length"]
ok("the bar grows while typing", now > before + 40, (before, now))
keys(DOWN); ok("arrow down picks the next", res()["index"] == 1, res()["index"])
keys(UP, UP); r = res(); ok("arrow up wraps around", r["index"] == len(r["list"]) - 1, r["index"])
click(x, Y); ok("clicking the bar keeps it open", st()["sheet"] == "search" and res()["query"] == "firefox", st()["sheet"])
keys(ESC); ok("escape clears first", st()["sheet"] == "search" and res()["query"] == "", res())
keys(ESC); ok("then closes", st()["sheet"] == "", st()["sheet"])
time.sleep(.6)
click(x, Y); typed("12-5"); ok("does sums", res()["list"][0][0] == "7", res()["list"])
keys(ENTER); ok("enter runs it and closes", st()["sheet"] == "", st()["sheet"])
click(x, Y); typed("goo"); r = res(); shot("s-set"); ok("finds Slosh settings", any("Slosh settings" in n for _, n in r["list"]), r["list"])
click(1500, 300); ok("a click elsewhere closes it", st()["sheet"] == "", st()["sheet"])
click(x, Y); click(pill["start"] - 40, Y); ok("clicking Start switches to the launcher", st()["sheet"] == "launcher", st()["sheet"])
call("slosh", "close"); time.sleep(.5)
for junk in ("<b>x</b>&amp;", "%s%s", "\\", "$(reboot)", "(" * 300, "é漢字🙂", "9" * 400 + "+1", "x" * 5000):
    call("slosh", "search"); call("probe", "type", junk); time.sleep(.3)
    ok(f"survives {junk[:12]!r}", q.poll() is None and res()["query"] == junk, q.poll()); call("slosh", "close"); time.sleep(.1)
call("slosh", "search"); time.sleep(.6); typed("-rf"); r = res()      # As a command argument it would be read as an option
ok("survives '-rf'", q.poll() is None and r["query"] == "-rf" and r["list"][-1][1] == "Search the web", r); call("slosh", "close"); time.sleep(.4)
for e in ("left", "top"):
    call("slosh", "set", "edge", json.dumps(e)); time.sleep(1.2); call("slosh", "search"); time.sleep(.7)
    typed("fire"); shot("s-" + e); r = res(); ok(f"typing works on the {e} edge", r["query"] == "fire", r); call("slosh", "close"); time.sleep(.4)
import re
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon", l, re.I)})
ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
