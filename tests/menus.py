"""App and tray menus, End Task, Super keys and desktops. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/menus.py [apps|tray|keys]"
"""
import os, re, importlib.util
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def put(k, v, wait=.6): call("slosh", "set", k, json.dumps(v)); time.sleep(wait)
def click(x, y, b=272, wait=700): mouse(f"m {x} {y} w 80 d {b} w 40 u {b} w {wait}")
def menu(): return json.loads(call("probe", "menu"))
def texts(): return [m[0] for m in menu()]
def task(n): return json.loads(call("probe", "task", n) or "null")
def alive(p): return p.poll() is None
def running(pid):
    try: return open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split()[0] != "Z"
    except OSError: return False
def row(name):      # Middle of a row of the open menu: it is 250 wide, its rows 32 and lines 9
    rows = menu(); i = [m[0] for m in rows].index(name); tall = sum(32 if m[0] else 9 for m in rows) + 16
    top = 1080 - 60 - tall; return top + 8 + sum(32 if m[0] else 9 for m in rows[:i]) + 16
spec = importlib.util.spec_from_file_location("endtask", D + "/scripts/endtask.py"); endtask = importlib.util.module_from_spec(spec); spec.loader.exec_module(endtask)
PART = sys.argv[1] if len(sys.argv) > 1 else ""
if PART in ("", "apps"):      # End Task first on plain processes
    KIDS = "import subprocess,time,sys; a=subprocess.Popen(['sleep','300']); b=subprocess.Popen(['sh','-c','sleep 301 & sleep 302']); print(a.pid,b.pid,flush=True); time.sleep(300)"
    app = subprocess.Popen([sys.executable, "-c", KIDS], stdout=subprocess.PIPE, text=True); kids = [int(x) for x in app.stdout.readline().split()]; other = subprocess.Popen(["sleep", "303"]); time.sleep(.3)
    fam = {p["pid"] for p in endtask.family(endtask.snapshot(), app.pid)}
    ok("End Task finds an app's children", {app.pid, *kids} <= fam and len(fam) == 5, fam)
    ok("but not its neighbor or its launcher", other.pid not in fam and os.getpid() not in fam and q.pid not in fam, fam)
    ok("nor what runs the desktop", not any(endtask.family(endtask.snapshot(), p) for p in (1, q.pid, *[p["pid"] for p in endtask.snapshot().values() if p["name"] in ("kwin_wayland", "plasmashell", "systemd")])))
    endtask.end([app.pid]); app.wait(); ok("it ends all of them and nothing else", not any(map(running, fam)) and alive(other), [p for p in fam if running(p)])
    deaf = subprocess.Popen([sys.executable, "-c", "import signal,time; signal.signal(15, signal.SIG_IGN); print(1,flush=True); time.sleep(300)"], stdout=subprocess.PIPE); deaf.stdout.readline(); t = time.time(); endtask.end([deaf.pid]); ok("one that does not listen ends too", deaf.wait() == -9 and time.time() - t < 3, time.time() - t); other.kill()
    # The app menu
    open(S + "/tucks.qml", "w").write('''import QtQuick
    Window { id: w; visible: true; width: 300; height: 200; title: "Tucks away"; onClosing: e => { e.accepted = false; showMinimized() } }''')
    # It has a helper without a window, and has opened another app
    tucks = subprocess.Popen(["sh", "-c", 'sleep 304 & echo $!; dolphin --new-window /usr >/dev/null 2>&1 & echo $!; exec qml6 "$0"', S + "/tucks.qml"], env=dict(env, QT_QPA_PLATFORM="wayland"), stdout=subprocess.PIPE, text=True)
    helper, opened = int(tucks.stdout.readline()), int(tucks.stdout.readline()); put("groupApps", False, 4); t = task("Tucks"); ok("another app opened from it is known", opened in t["others"] and tucks.pid not in t["others"], (opened, t))
    click(t["at"], Y, 273); m = texts(); shot("m-app"); ok("End Task stands above Close", "End Task" in m and m[m.index("End Task") + 1] == "Close", m)
    click(t["at"], row("Close"), wait=2200); t = task("Tucks"); ok("an app that minimizes instead of closing counts as closed", t["small"] and t["tucked"], t)
    click(t["at"], Y); time.sleep(.4); t = task("Tucks"); ok("a click brings it back", not t["small"] and not t["tucked"], t)
    click(t["at"], Y, 273); click(t["at"], row("End Task"), wait=2500); ok("End Task really ends it", not alive(tucks) and task("Tucks") is None and alive(w), (tucks.poll(), task("Tucks")))
    ok("with its helper, but not the app it opened", not running(helper) and running(opened), (running(helper), running(opened))); os.kill(opened, 15); time.sleep(1)
    for name, wants in (("Firefox", ["New Window"]), ("Dolphin", None)):
        at = json.loads(call("probe", "where", name) or "null")
        if at is None: continue
        click(at, Y, 273); m = texts(); ok(f"{name} offers a new window once", len([x for x in m if re.search("new.*window$", x, re.I) and "rivate" not in x]) == 1, m); call("slosh", "close"); time.sleep(.3)
if PART in ("", "tray"):
    # Tray menus
    log = open(S + "/tray.txt", "w"); icon = subprocess.Popen([sys.executable, D + "/tests/traymenu.py"], stdout=log); time.sleep(1.5)
    def did(): return re.findall(r"did [\w ]+", open(S + "/tray.txt").read())
    def tray():
        at = json.loads(call("probe", "where", "Hidden icons")); click(at, Y, wait=900); click(at, 1080 - 60 - 32, 273, 900); return at
    at = tray(); m = menu(); shot("m-tray"); ok("a tray menu opens in Slosh", st()["sheet"] == "menu" and [x[0] for x in m if x[0]][:3] == ["Show & go", "Notify", "Not now"], m)
    ok("with its checkbox and what is off", any(x[1] and x[1][1] == 2 for x in m) and any(x[1] and not x[1][0] for x in m), m)
    notify = next(x[0] for x in m if "otify" in x[0]); click(at, row(notify), wait=700); ok("a checkbox can be clicked", did() == ["did Notify"] , did())
    at = tray(); sub = next((x[0] for x in menu() if x[1] and x[1][2]), None); click(at, row(sub), wait=900); m = texts(); shot("m-sub"); ok("a submenu opens in place", any("Away" in x for x in m) and any("Status" in x for x in m), m)
    click(at, row(m[0])); ok("and goes back", any("Quit" in x for x in texts()), texts()); click(at, row(next(x for x in texts() if "tatus" in x)), wait=900); click(at, row(next(x for x in texts() if "way" in x))); ok("its items work", did()[-1:] == ["did Away"], did())
    at = tray(); off = next(x[0] for x in menu() if "ot now" in x[0]); click(at, row(off)); ok("what is off stays off", st()["sheet"] == "menu" and len(did()) == 2, did()); icon.kill(); time.sleep(.8); ok("the app quitting under it does no harm", alive(q)); call("slosh", "close"); time.sleep(.4)
if PART in ("", "keys"):
    # Desktops and Super
    META, SHIFT = 125, 42; NUM = lambda n: n + 1
    def desk(): return json.loads(call("probe", "desktops"))
    put("desktopCount", 5, 4); ok("five desktops", desk() == [0, 5], desk()); shot("m-dots")
    mouse(f"h {META} w 40 r {META} w 700"); ok("Super opens search", st()["sheet"] == "search", st()["sheet"]); mouse(f"h {META} w 40 r {META} w 600"); ok("and closes it", st()["sheet"] == "", st()["sheet"])
    mouse(f"h {META} w 40 k 31 w 40 r {META} w 700"); ok("Super+S too, once", st()["sheet"] == "search", st()["sheet"]); call("slosh", "close"); time.sleep(.3)
    for n in (3, 5, 1): mouse(f"h {META} w 30 h {SHIFT} w 30 k {NUM(n)} w 30 r {SHIFT} w 20 r {META} w 500"); ok(f"Super+Shift+{n} goes to desktop {n}", desk()[0] == n - 1 and st()["sheet"] == "", (desk(), st()["sheet"]))
    at = json.loads(call("probe", "where", "Dolphin") or "null"); pins = json.loads(call("slosh", "get", "pinned")).split(",")
    fake = S + "/share"; n = pins.index("org.kde.dolphin") + 1; mouse(f"h {META} w 30 k {NUM(n)} w 30 r {META} w 3500"); ok(f"Super+{n} opens the pinned app", any(p["name"] == "dolphin" for p in endtask.snapshot().values() if p["group"] == endtask.read(os.getpid())["group"]))
    put("superAlone", "launcher", 1); mouse(f"h {META} w 40 r {META} w 700"); ok("Super can open the launcher instead", st()["sheet"] == "launcher", st()["sheet"]); call("slosh", "close")
    def kde(m, sig, *a): return subprocess.run(["busctl", "--user", "--json=short", "call", "org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel", m, sig, *map(str, a)], capture_output=True, text=True).stdout
    def holds(k): r = kde("globalShortcutsByKey", "(ai)(i)", 4, k, 0, 0, 0, 0); return [x[2] for x in json.loads(r)["data"][0]] if r else None
    M1 = 0x10000000 | ord("1"); put("superKeys", False, 2); ok("off lets go of the keys", holds(M1) == [], holds(M1))
    kde("doRegister", "as", 4, "plasmashell", "task 1", "plasmashell", "Task 1"); kde("setShortcutKeys", "asa(ai)u", 4, "plasmashell", "task 1", "plasmashell", "Task 1", 1, 4, M1, 0, 0, 0, 2)
    kde("doRegister", "as", 4, "unisic", "shoot", "Unisic", "Shoot"); M2 = 0x10000000 | ord("2"); kde("setShortcutKeys", "asa(ai)u", 4, "unisic", "shoot", "Unisic", "Shoot", 1, 4, M2, 0, 0, 0, 2)
    put("superKeys", True, 2.5); ok("on takes them from Plasma's panel", holds(M1) == ["slosh"], holds(M1)); ok("but not from another app", holds(M2) == ["unisic"], holds(M2))
    put("superKeys", False, 2.5); ok("and off gives them back", holds(M1) == ["plasmashell"], holds(M1))
    # Where KDE does not answer, as on another desktop, the backup is neither made nor lost
    K = S + "/nokde"; B = K + "/slosh/keys-before.json"; os.makedirs(K + "/slosh"); alone = dict(os.environ, XDG_CONFIG_HOME=K, DBUS_SESSION_BUS_ADDRESS="unix:path=/nonexistent")
    def script(*a): return subprocess.run([sys.executable, "-I", D + "/scripts/keys.py", *a], env=alone, capture_output=True, text=True).returncode
    ok("without KDE no key counts as taken", script("on", "apps") and not os.path.exists(B))
    old = json.dumps({"taken": {"a": {"id": ["x", "a", "X", "A"], "keys": [1]}, "b": {"id": ["x", "b", "X", "B"], "keys": [2]}}, "done": ["app1"]}); open(B, "w").write(old)
    ok("nor as given back", script("off") and open(B).read() == old)
    spec = importlib.util.spec_from_file_location("keys", D + "/scripts/keys.py"); k = importlib.util.module_from_spec(spec); spec.loader.exec_module(k); k.before = B
    k.call = lambda m, s, *a: None if m == "setForeignShortcutKeys" and "a" in a else []; k.off(); left = json.load(open(B)); ok("what KDE refuses stays saved", list(left["taken"]) == ["a"] and left["done"] == [], left)
    k.call = lambda m, s, *a: []; k.off(); ok("and is gone once it is given back", not os.path.exists(B))
    put("desktopCount", 2, 3); ok("fewer desktops", desk()[1] == 2, desk())
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|pixmap|Could not load icon", l, re.I)}); ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
