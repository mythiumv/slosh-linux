"""Watches the bar frame by frame. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/motion.py"
"""
import os, re
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-m", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def recorded(): return json.loads(call("probe", "recorded"))
def where(tip): return json.loads(call("probe", "where", tip) or "null")
def click(x, y, wait=700, b=272): mouse(f"m {x} {y} w 60 d {b} w 40 u {b} w {wait}")
time.sleep(1)
# Search and the apps next to it
pill = [p for p in st()["pills"] if p["side"] == "start"][1]; x = pill["start"] + 90
call("probe", "record"); click(x, Y, 1200); f = recorded()
def gaps(f): return [(s["t"], round(s["apps"][0] - s["search"], 1), round(s["pills"][1][1] - s["apps"][-1], 1)) for s in f if s["apps"]]
g = gaps(f); print("   opening", g[::6])
for i, what in ((1, "search bar"), (2, "pill")):
    v = [a[i] for a in g]; ok(f"apps keep their distance to the {what} while it opens", max(v) - min(v) < 2, (min(v), max(v)))
mouse(f"m {x} {Y} w 500"); s = st(); ok("the blob is on the search bar", s["aimed"] and s["aimed"]["a"] <= x <= s["aimed"]["b"], s["aimed"]); shot("m-search")
call("probe", "record"); call("slosh", "close"); time.sleep(1.2); g = gaps(recorded())
for i, what in ((1, "search bar"), (2, "pill")):
    v = [a[i] for a in g]; ok(f"and while it closes, {what}", max(v) - min(v) < 2, (min(v), max(v)))
# Tray
log = open(S + "/tray.txt", "w")
icons = subprocess.Popen(["qml6", "--apptype", "widget", D + "/tests/tray.qml"], env=dict(env, QT_QPA_PLATFORM="wayland"), stdout=log, stderr=log); time.sleep(2)
at = where("Hidden icons"); click(at, Y, 1500); s = st()
ok("the blob stays at the arrow", s["aimed"] and s["aimed"]["a"] <= at <= s["aimed"]["b"], (at, s["aimed"]))
mouse("m 1600 700 w 1200"); s = st(); ok("also with the cursor elsewhere", s["aimed"] and s["aimed"]["a"] <= at <= s["aimed"]["b"], (at, s["aimed"])); shot("m-tray")
call("slosh", "close"); time.sleep(.5)
# Settings
call("slosh", "settings"); time.sleep(2); shot("m-settings")
ORDER = "look motion layout bar apps media lab stats tasks clock system quick switcher keys clips actions custom profiles".split()
for a, b in (("look", "clock"), ("clock", "look"), ("look", "motion"), ("motion", "look"), ("layout", "bar"), ("bar", "profiles"), ("profiles", "look")):
    call("slosh", "page", a); time.sleep(1.5); call("probe", "record"); call("slosh", "page", b); time.sleep(1.5); f = recorded()
    m = [s["menu"] for s in f]; dt = [q["t"] - p["t"] for p, q in zip(f, f[1:])]
    goal = 0 + ORDER.index(b) * 36; low, high = sorted((0 + ORDER.index(a) * 36, goal))
    late = next((s["t"] for i, s in enumerate(f) if all(abs(t[0] - goal) < 2 and abs(t[1] - 34) < 2 for t in m[i:])), None)
    first = next((s["t"] for s in f if s["menu"] != m[0]), None)
    print(f"    {a}>{b}: longest frame {max(dt)} ms, moves at {first}, rests at {late}, height {min(t[1] for t in m):.0f}-{max(t[1] for t in m):.0f}, reach {min(t[0] for t in m)-low:.0f}/{max(t[0]+t[1] for t in m)-high-34:.0f}")
    ok(f"{a} to {b} is smooth", max(dt) < 50 and late is not None and late < 700, (max(dt), late))
q.terminate(); w.kill(); rat.kill(); icons.kill()
sys.exit(bool(failures))
