"""Every popup on one screen edge, judged by the pixels it changes. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/edges.py top|bottom|left|right"
"""
import os, re
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
E = sys.argv[1]; upright = E in ("left", "right"); DEEP = 50      # Bar and its gap to the edge
W, H, Z = 480, 270, 4
def look():
    subprocess.run(["spectacle", "-b", "-n", "-f", "-o", S + "/e.png"], capture_output=True)
    return subprocess.run(["ffmpeg", "-v", "error", "-i", S + "/e.png", "-vf", f"scale={W}:{H}", "-f", "rawvideo", "-pix_fmt", "gray", "-"], capture_output=True).stdout
def changed(a, b):      # The box around what changed away from the bar, in screen pixels
    xs, ys = [], []
    for y in range(H):
        for x in range(W):
            X, Y = x * Z, y * Z
            if {"top": Y < DEEP, "bottom": Y >= 1080 - DEEP - 3, "left": X < DEEP, "right": X >= 1920 - DEEP - 3}[E]: continue
            if abs(a[y * W + x] - b[y * W + x]) > 8: xs.append(X); ys.append(Y)
    return (min(xs), min(ys), max(xs) + Z, max(ys) + Z) if xs else None
def at(m): return {"top": (m, 28), "bottom": (m, 1052), "left": (28, m), "right": (1892, m)}[E]
def where(n): return json.loads(call("probe", "where", n) or "null")
def beside(b, m, near=26):    # Next to the bar, on the screen, and in line with its button
    if not b: return False
    far = {"top": b[1] - DEEP, "bottom": 1080 - DEEP - b[3], "left": b[0] - DEEP, "right": 1920 - DEEP - b[2]}[E]
    lo, hi = (b[1], b[3]) if upright else (b[0], b[2])
    return -4 <= far <= near and lo - 6 <= m <= hi + 6 and b[0] >= 0 and b[1] >= 0 and b[2] <= 1920 and b[3] <= 1080
w.kill(); w.wait(); mouse("m 900 500 w 100")
icons = subprocess.Popen(["qml6", "--apptype", "widget", D + "/tests/tray.qml"], env=dict(env, QT_QPA_PLATFORM="wayland"), stderr=subprocess.DEVNULL)
call("slosh", "set", "edge", json.dumps(E)); time.sleep(3)
rest = look(); start = st()["pills"][0]["start"] + 22
for name, key, by in (("launcher", start, "launcher"), ("telemetry", None, "telemetry"), ("quick settings", where("Quick settings"), "quick"), ("search", None, "search")):
    call("slosh", by); time.sleep(1.1); s = st(); m = key if key is not None else (s["aimed"]["a"] + s["aimed"]["b"]) / 2
    b = changed(rest, look()); ok(f"{E}: {name} opens beside its place", s["sheet"] == by and beside(b, m), (s["sheet"], b, m)); call("slosh", "close"); time.sleep(.6)
ok(f"{E}: they leave nothing behind", changed(rest, look()) is None, changed(rest, look()))
app = where("Firefox")
for name, m, button, near in (("hidden icons", where("Hidden icons"), 272, 26), ("an app's menu", app, 273, 26)):
    x, y = at(m); mouse(f"m {x} {y} w 80 d {button} w 40 u {button} w 1000"); b = changed(rest, look()); ok(f"{E}: {name} opens beside it", beside(b, m, near), (b, m))
    call("slosh", "close"); mouse("m 900 500 w 600")
x, y = at(app); mouse(f"m {x} {y} w 1200"); b = changed(rest, look()); ok(f"{E}: the tip shows beside it", beside(b, app), (b, app)); mouse("m 900 500 w 700")
subprocess.run(["notify-send", "Hello", "A test message"]); time.sleep(1.2); b = changed(rest, look()); ok(f"{E}: a notification stays clear of the bar", bool(b) and b[2] <= 1920 and b[3] <= 1080 and b[0] > 1000, b)
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|pixmap|Could not load icon", l, re.I)}); ok("no warnings", not bad, bad[:6])
q.terminate(); rat.kill(); icons.kill()
sys.exit(bool(failures))
