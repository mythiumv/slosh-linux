"""Snapping, quiet in fullscreen, the timer and the update notice. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/cook.py snap"    or quiet, timer, updates
"""
import http.server, json, os, re, sys, threading
HERE = os.path.dirname(os.path.abspath(__file__)); part = sys.argv[1]
R = os.environ["XDG_RUNTIME_DIR"]
if "slosh-nested" not in R: raise SystemExit("Run this through nested.sh.")
if part == "updates":
    answer = {"code": 200, "body": {}}; asked = []
    class Site(http.server.BaseHTTPRequestHandler):
        def log_message(self, *a): pass
        def do_GET(self):
            asked.append(self.path); b = json.dumps(answer["body"]).encode(); self.send_response(answer["code"]); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site); threading.Thread(target=server.serve_forever, daemon=True).start()
    def commits(*names): answer.update(code=200, body={"status": "ahead", "commits": [{"sha": f"{i + 1:040x}", "commit": {"message": n + "\n\nMore"}} for i, n in enumerate(names)]})
    commits("Slosh for Linux: One", "Two <b>"); V = "a" * 40; os.mkdir(R + "/bin")
    open(R + "/bin/checkupdates", "w").write(f"#!/bin/sh\ncat {R}/packs 2>/dev/null\n"); os.chmod(R + "/bin/checkupdates", 0o755); open(R + "/packs", "w").write("a 1 -> 2\nb 1 -> 2\n")
    os.environ.update(SLOSH_UPDATES=f"http://127.0.0.1:{server.server_port}", SLOSH_VERSION=V, PATH=R + "/bin:" + os.environ["PATH"])
exec(open(HERE + "/mouse.py").read().split("pills=st()")[0].replace("__file__", "HERE + '/x.py'"))
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def until(test, most=6):
    end = time.time() + most
    while time.time() < end:
        v = test()
        if v: return v
        time.sleep(.1)
def look(n): return json.loads(call("probe", "part", n))
def popups(): return json.loads(call("probe", "notices"))
def ran(): return json.loads(call("probe", "tiles"))["ran"]
def put(k, v): call("slosh", "set", k, json.dumps(v))
def click(p, wait=500): mouse(f"m {p[0]} {p[1]} w 120 d 272 w 50 u 272 w {wait}")
def bus(*a): return subprocess.run(["busctl", "--user", "--json=short", "call", *a], env=env, capture_output=True, text=True).stdout
def rc(k): return subprocess.run(["kreadconfig6", "--file", "kwinrc", "--group", "Windows", "--key", k], env=env, capture_output=True, text=True).stdout.strip()

if part == "snap":
    W, H, top = 1920, 1080, 1010
    def info():
        found = json.loads(bus("org.kde.KWin", "/WindowsRunner", "org.kde.krunner1", "Match", "s", "slosh stress"))["data"][0]
        i = json.loads(bus("org.kde.KWin", "/KWin", "org.kde.KWin", "getWindowInfo", "s", found[0][0].split("_", 1)[1]))["data"][0]
        return {k: i[k]["data"] for k in ("x", "y", "width", "height", "maximizeHorizontal", "maximizeVertical")}
    def g(): i = info(); return [round(i[k]) for k in ("x", "y", "width", "height")]
    def drag(x, y, hold=0, esc=False, title=False):
        a = g(); fx, fy = a[0] + a[2] / 2, a[1] + (12 if title else a[3] / 2)
        mouse(f"m {fx} {fy} w 150 " + ("" if title else "h 125 w 60 ") + f"d 272 w 60 " + " ".join(f"m {fx + (x - fx) * i / 10:.0f} {fy + (y - fy) * i / 10:.0f} w 20" for i in range(1, 11)) + (" k 1 w 100" if esc else "") + f" w {hold} u 272 w 60 " + ("" if title else "r 125 ") + "w 500")
    before = [rc("ElectricBorderTiling"), rc("ElectricBorderMaximize")]
    ok("off at first, and Plasma's own is left alone", look("snap")["done"] == "off" and before == ["", ""], (look("snap"), before))
    put("snap", True); ok("KWin takes it", until(lambda: not look("snap")["busy"] and look("snap")["done"] != "off") and look("snap")["problem"] == "", look("snap")); ok("Plasma's preview is off meanwhile", [rc("ElectricBorderTiling"), rc("ElectricBorderMaximize")] == ["false", "false"])
    drag(700, 500); free = g(); ok("in the middle nothing happens", free[2] < 400, free); bar = 1080 - 0
    drag(1, 500, 300); a = g(); ok("left edge: the left half", a[0] == 0 and a[1] == 0 and a[2] == 960 and 900 < a[3] < 1080, a); low = a[3]
    drag(1918, 500); a = g(); ok("right edge: the right half", a == [960, 0, 960, low], a)
    drag(1918, 3); a = g(); ok("a corner: a quarter", a == [960, 0, 960, round(low / 2)], a); drag(2, 1076); a = g(); ok("the lower one too", a[0] == 0 and a[2] == 960 and abs(a[1] - low / 2) <= 1 and abs(a[1] + a[3] - low) <= 1, a)
    drag(800, 400); a = g(); ok("away from there its old size is back, under the pointer", a[2:] == free[2:] and a[0] < 800 < a[0] + a[2], (a, free))
    drag(900, 2); i = info(); ok("the top maximizes", i["maximizeVertical"] and i["maximizeHorizontal"], i)
    drag(700, 800); a = g(); ok("and lets go again", a[2:] == free[2:], a)
    put("snapGap", 10); put("snapSplit", 60); put("snapTop", "upper half"); time.sleep(.5); until(lambda: not look("snap")["busy"]); drag(1, 500); a = g(); ok("with your sizes and space", a[:2] == [10, 10] and a[2] == round((1920 - 10) * .6 - 10) and a[3] == low - 20, a); left = a
    drag(1918, 500); a = g(); ok("the same space in between", a[0] - left[0] - left[2] == 10 and a[0] + a[2] == 1910, (left, a)); drag(900, 2); a = g(); ok("the top can be a half", a[2] == 1900 and a[3] < 540, a)
    drag(900, 500); a = g(); drag(1, 500, esc=True, title=True); ok("Esc while dragging leaves it be", g() == a, (a, g()))
    drag(700, 500); drag(1, 400, title=True); ok("by its title bar too", g() == left, (g(), left)); drag(700, 500); drag(30, 500); a = g(); ok("near is not at the edge", a[2] == free[2], a); put("snapNear", 60); time.sleep(.5); until(lambda: not look("snap")["busy"]); drag(700, 500); drag(30, 500); ok("unless you want it to be", g()[2] == left[2], g())
    put("snap", False); time.sleep(.5); until(lambda: not look("snap")["busy"]); ok("off, Plasma's own is back", [rc("ElectricBorderTiling"), rc("ElectricBorderMaximize")] == before and not os.path.exists(S + "/cfg/plasma-snap-before")); ok("and KWin forgot it", '"data":[false]' in bus("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "isScriptLoaded", "s", "slosh-snap"))

if part == "quiet":
    full = lambda: json.loads(call("probe", "full"))
    send = lambda *a: subprocess.run(["notify-send", *a], env=env)
    ok("an ordinary window is no game", not full()[0], full()); put("noticeTime", 2)
    open(S + "/f.qml", "w").write('import QtQuick\nWindow { visible: true; visibility: Window.FullScreen; color: "teal"; title: "game" }')
    f = subprocess.Popen(["qml6", S + "/f.qml"], env=env); ok("one in fullscreen is", until(lambda: full()[0]), full())
    send("One"); send("Two"); send("-u", "critical", "Fire"); time.sleep(.6); ok("only urgent ones pop up", popups() == ["Fire"], popups()); shot("q-game"); ok("the others wait in the list", {"One", "Two"} <= {n["title"] for n in look("calendar")["list"]})
    f.kill(); f.wait(); ok("then you are told", until(lambda: "2 notifications while you were in fullscreen" in popups()), popups()); shot("q-after")
    ok("but not kept", not any("while you" in n["title"] for n in look("calendar")["list"]))
    y = 1080 - 44 - 90; click([1730, y], 900) if popups()[0].startswith("2") else None; ok("a click on that shows them", st()["sheet"] == "calendar", (st()["sheet"], popups())); call("slosh", "close"); time.sleep(.5)
    put("noticeGame", False); f = subprocess.Popen(["qml6", S + "/f.qml"], env=env); until(lambda: full()[0]); send("Three"); time.sleep(.5); ok("unless you turn that off", "Three" in popups(), popups()); f.kill(); time.sleep(1.8); ok("then nothing is counted", not any("while you" in p for p in popups()), popups())

if part == "timer":
    put("noticeTime", 2); ok("no timer at first", not look("timer")["on"])
    call("slosh", "calendar"); time.sleep(1.4); shot("t-idle"); p = look("calendar")["timer"]; click(p); t = look("timer"); ok("Start starts ten minutes", t["on"] and 595 < t["left"] <= 600, t); shot("t-on")
    click(look("calendar")["timer"]); ok("Stop stops it", not look("timer")["on"]); call("slosh", "close"); time.sleep(.5); shot("t-off")
    ok("from a terminal too", call("slosh", "timer", "90") == "1:30:00", call("slosh", "timer", "90")); time.sleep(.4); shot("t-bar"); ok("0 stops it", call("slosh", "timer", "0") == "stopped")
    call("slosh", "timer", "0.05"); ok("at the end you are told, until you dismiss it", until(lambda: "Time is up" in popups()), popups()); shot("t-end"); time.sleep(2.6); ok("it stays", "Time is up" in popups()); ok("with a sound", any("alarm" in r for r in ran()) and not look("timer")["on"], ran())
    n = len(ran()); put("timerSound", False); call("slosh", "timer", "0.02"); time.sleep(2); ok("or without", len(ran()) == n)

if part == "updates":
    ok("it looks by itself", until(lambda: "Slosh has an update" in popups()), (look("updates"), popups())); u = look("updates"); ok("and compares your version", asked[0] == f"/compare/{V}...main", asked); ok("newest first", u["news"] == ["Two <b>", "One"] and u["system"] == 2, u); shot("u-notice")
    m = u["memory"]; ok("it remembers what it told you", m["slosh"] == f"{2:040x}" and m["checked"] > 0, m)
    def again(): n = len(asked); call("slosh", "close"); return n
    call("slosh", "updates"); ok("asked, it says so at once", until(lambda: "Looking for updates" in popups()), popups()); time.sleep(1); ok("and answers again", len(asked) == 2)
    answer["body"] = {"status": "identical", "commits": []}; open(R + "/packs", "w").close(); call("slosh", "updates"); ok("or says all is up to date", until(lambda: "Everything is up to date" in popups()), popups())
    answer["code"] = 404; call("slosh", "updates"); time.sleep(.8); ok("a version of your own is no problem", look("updates")["problem"] == "" and look("updates")["news"] == [])
    answer["code"] = 500; call("slosh", "updates"); ok("GitHub being away is told, when you ask", until(lambda: "GitHub did not answer" in popups()), popups())
    call("probe", "act", "updates", "install", "slosh"); ok("the button opens the updater", ran()[-1].endswith("scripts/update.sh slosh"), ran())
    # The updater, with a Slosh of its own
    G = R + "/repo"; H = R + "/home"; os.makedirs(H); sh = lambda c, **k: subprocess.run(["bash", "-c", c], capture_output=True, text=True, env=dict(env, XDG_DATA_HOME=H, SLOSH_SOURCE=G, HOME=H, GIT_CONFIG_GLOBAL="/dev/null", GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t"), **k)
    sh(f"git init -q -b main {G} && cd {G} && echo 'touch {R}/did-$(cat $(dirname $0)/n)' > install.sh && echo 1 > n && git add -A && git commit -qm First")
    up = lambda say: sh(f"bash {D}/scripts/update.sh slosh here", input=say)
    r = up("n\n\n"); ok("no means no", "Nothing was changed" in r.stdout and not os.path.exists(R + "/did-1"), r); r = up("\n\n"); ok("yes installs", os.path.exists(R + "/did-1") and "First" in r.stdout, r)
    sh(f"cd {G} && echo 2 > n && git commit -qam Second"); r = up("y\n\n"); ok("next time it gets the new one", os.path.exists(R + "/did-2") and "Second" in r.stdout, r); sh(f"mv {G} {G}2"); os.remove(R + "/did-2"); r = up("y\n\n"); ok("offline changes nothing", "did not work" in r.stdout and not os.path.exists(R + "/did-2") and r.returncode == 1, r)
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if re.search("TypeError|ReferenceError|Unable to assign|[Bb]inding loop|is not a type", l)}); ok("no complaints", not bad, bad[:6])
q.terminate(); rat.kill()
sys.exit(failures > 0)
