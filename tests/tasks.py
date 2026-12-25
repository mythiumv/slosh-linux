"""The task manager. It shows your real processes, so only those started here may be ended:
Slosh refuses all others in tests.
tests/nested.sh 1 "python3 $PWD/tests/tasks.py sort|list|end|rest|cost"
"""
import os, sys
if sys.argv[1:2] == ["app"]:      # An app with a window and two helpers, and maybe a second app opened from it
    import gi, subprocess
    gi.require_version("Gtk", "4.0")
    from gi.repository import Gtk
    name = sys.argv[2]
    kids = [subprocess.Popen(["sleep", "300"]) for _ in range(2)]
    if len(sys.argv) > 3: kids.append(subprocess.Popen([sys.executable, __file__, "app", sys.argv[3]]))
    print(*[k.pid for k in kids], flush=True)
    from gi.repository import GLib; GLib.set_prgname("org.slosh." + name)
    def start(app): Gtk.ApplicationWindow(application=app, title=name, default_width=300, default_height=200).present()
    app = Gtk.Application(application_id="org.slosh." + name); app.connect("activate", start); app.run(None); sys.exit()

import re
PART = sys.argv[1] if len(sys.argv) > 1 else "list"
D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
exec(open(D + "/tests/mouse.py").read().split("pills=st()")[0].replace("os.path.abspath(__file__)", repr(D + "/tests/mouse.py")))
SHOT = os.environ.get("SHOTS"); own = []
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def put(k, v, wait=.5): call("slosh", "set", k, json.dumps(v)); time.sleep(wait)
def look(): return json.loads(call("probe", "part", "tasks"))
def act(what, value=""): return json.loads(call("probe", "act", "tasks", what, value))
def procs(what="", value=""): return json.loads(call("probe", "act", "procs", what, value))
def rows(name=None): return [r for r in look()["rows"] if len(r) > 1 and (name is None or r[1] == name)]
def click(p, b=272, wait=300): mouse(f"m {p[0] - 4} {p[1]} w 60 m {p[0]} {p[1]} w 80 d {b} w 40 u {b} w {wait}")
def key(*c, wait=300): mouse(" ".join(f"k {x} w 40" for x in c) + f" w {wait}")
def away(): mouse("m 300 1000 w 300")
def alive(pid):
    try: return open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split()[0] != "Z"
    except OSError: return False
def mine(*pids): own.extend(pids); procs("mine", ",".join(map(str, own)))
def until(test, most=8):
    t = time.time()
    while time.time() - t < most:
        r = test()
        if r: return r
        time.sleep(.2)
    return test()
def closed():
    for _ in range(4):
        if look() is None: break
        call("slosh", "tasks"); time.sleep(.7)
def opened(): call("slosh", "tasks"); until(lambda: look() and len(rows()) > 10); time.sleep(1.2)
UP, DOWN, LEFT, RIGHT, DEL, ESC, ENTER = 103, 108, 105, 106, 111, 1, 28

if PART == "sort":      # Made-up processes, so nothing here is real
    def p(pid, name, parent, group, born=0, safe=0, **more): return dict({"pid": pid, "name": name, "parent": parent, "group": group, "born": born or pid, "safe": safe, "user": "me", "exe": "", "cmd": ""}, **more)
    A, U = "/user.slice/u/app.slice/", "/user.slice/u/"
    info = [p(2, "kthreadd", 0, "/", safe=2, kernel=True), p(3, "worker", 2, "/", safe=2, kernel=True), p(4, "sshd", 1, "/system.slice/sshd.service", safe=2),
        p(10, "electron", 1, A + "app-chat-10.scope"), p(11, "electron", 10, A + "app-chat-10.scope"), p(12, "helper", 1, A + "app-chat-10.scope"),
        p(20, "kitty", 1, A + "app-kitty-20.scope"), p(21, "zsh", 20, A + "app-kitty-20.scope"), p(22, "editor", 21, A + "app-kitty-20.scope"), p(23, "lsp", 22, A + "app-kitty-20.scope"),
        p(30, "syncer", 1, A + "app-syncer@autostart.service"), p(40, "kwin_wayland", 1, U + "session.slice/plasma-kwin.service", safe=1), p(41, "portal", 1, U + "session.slice/portal.service"),
        p(50, "qs", 1, A + "app-slosh@autostart.service", safe=1), p(60, "gone", 77, A + "app-chat-60.scope")]
    r = procs("sort", json.dumps({"info": {str(i["pid"]): i for i in info}, "windows": [{"pid": 10, "id": "chat", "name": "Chat"}, {"pid": 20, "id": "kitty", "name": "kitty"}, {"pid": 22, "id": "editor", "name": "Editor"}, {"pid": 999, "id": "x", "name": "X"}]}))
    h, k = r["home"], r["kinds"]
    ok("an app takes its helpers, orphans too", h["10"] == h["11"] == h["12"] == "a:chat", h)
    ok("an editor in a terminal is an app of its own", h["22"] == h["23"] == "a:editor" and h["20"] == h["21"] == "a:kitty", h)
    ok("apps with a window are apps", all(k[a][0] == "apps" for a in ("a:chat", "a:kitty", "a:editor")), k)
    ok("without one they are in the background", k[h["30"]][0] == "background" and k[h["60"]][0] == "background", k)
    ok("services and the desktop are the system", all(k[h[i]][0] == "system" for i in ("2", "4", "40", "41")), k)
    ok("the kernel is one entry", h["2"] == h["3"] == "kernel")
    ok("nothing of root, the desktop or Slosh can be ended", all(k[h[i]][3] != 0 and not k[h[i]][2] for i in ("2", "4", "40", "50")), k)
    ok("ending an app starts from its window", k["a:chat"][2] == [10] and k["a:editor"][2] == [22], k)
else:
    procs("mine", "0"); opened(); l = look()

if PART == "list":
    ok("it opens with everything", l["open"] and len(l["rows"]) > 30 and all(l["counts"].values()), l["counts"]); shot("t-list")
    n = procs()["now"]; ok("and what the PC does", n["cpu"]["load"] >= 0 and n["mem"]["total"] > 1e9 and n["disks"] and n["nets"], str(n)[:300])
    def order(c): i = {"cpu": 3, "memory": 4}[c]; away(); return [r[i] for r in rows() if not r[11] and r[2] == "background"]
    put("tasksSort", "memory", 1.5); m = order("memory"); ok("sorts by memory", m == sorted(m, reverse=True) and m[0] > m[-1], m[:5])
    put("tasksSort", "name", 1.5); m = [r[1].lower() for r in rows() if not r[11] and r[2] == "background"]; ok("and by name, from A", m[0] < m[-1], (m[0], m[-1]))
    act("find", "quickshell"); time.sleep(.5); s = rows(); ok("search", 0 < len(s) < 15, len(s)); act("find", "zzzz"); time.sleep(.4); ok("nothing found is no trouble", not rows()); act("clear"); time.sleep(.4)
    act("find", str(q.pid)); time.sleep(.5); ok("search by number", any(r[7] == q.pid or r[8] > 1 for r in rows()), rows()[:3]); act("clear"); time.sleep(.4)
    put("tasksGroups", False); ok("without groups there are no headings", all(len(r) > 1 for r in look()["rows"])); put("tasksGroups", True)
    a = len(rows()); put("tasksTree", False, 1.2); b = rows(); ok("every process by itself", len(b) > a and all(r[11] for r in b), (a, len(b))); put("tasksTree", True, 1.2)
    put("tasksColumns", "pid, user, nonsense, cpu"); ok("other columns", look()["columns"] == ["pid", "user", "cpu"], look()["columns"]); shot("t-columns"); put("tasksColumns", "cpu,memory,disk,gpu")
    key(DOWN, DOWN); c = look()["selected"]; key(UP); ok("arrows choose", c and look()["selected"] not in ("", c), (c, look()["selected"])); key(ESC); ok("Escape lets go", look()["selected"] == "", look()["selected"])
    key(30); ok("typing searches", look()["search"] == "a", look()["search"]); act("clear")
    act("maximize", "1"); time.sleep(1); shot("t-max"); ok("fills the screen", look()["w"] == 1920, look()["w"]); act("maximize", "0"); time.sleep(.8)
    many = [subprocess.Popen(["sleep", str(200 + i)]) for i in range(400)]; time.sleep(3); put("tasksTree", False, 1.5); l = look(); ok("400 more processes", len(l["rows"]) > 600, len(l["rows"]))
    t = time.time(); [act("scroll", str(y)) for y in range(0, 12000, 600)]; l = look(); ok("only the rows in sight exist", l["alive"] < 90, l["alive"])
    for m in many: m.kill(); m.wait()
    put("tasksTree", True, 1.5)

if PART == "end":
    def app(*names): a = subprocess.Popen([sys.executable, __file__, "app", *names], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True); return a, list(map(int, a.stdout.readline().split()))
    def entry(pid): return next((r for r in rows() if r[0] == f"w:{pid}"), None)
    def choose(want):       # With the arrows, and only true when that very one is chosen
        for _ in range(200):
            l = look(); keys = [r[0].split("@")[0] for r in l["rows"] if len(r) > 1]; now = l["chosen"].split("@")[0]
            if now == want: return True
            if want not in keys: return False
            key(UP if now in keys and keys.index(now) > keys.index(want) else DOWN, wait=40)
        return False
    a, kids = app("Boss", "Second"); b, others = app("Other"); second = kids[2]; away(); until(lambda: entry(a.pid) and entry(second) and entry(b.pid)); time.sleep(1.5); r = entry(a.pid)
    ok("an app with its helpers is one entry", r and r[2] == "apps" and r[8] == 3 and r[7] == a.pid, r); ok("one it opened is another", entry(second) and entry(second)[8] >= 3, entry(second))
    call("slosh", "tasks"); time.sleep(.8); ok("the shortcut brings it to the front", look() is not None)
    ok("found with the arrows", choose(f"w:{a.pid}"), look()["chosen"]); key(DEL, wait=700); ok("in tests, nothing else can be ended", alive(a.pid) and any("refused" in x for x in procs()["ran"]), procs()["ran"])
    mine(a.pid, b.pid, second, *others, *kids[:2]); key(DEL, wait=1500); a.poll(); ok("Delete ends it with its helpers", not alive(a.pid) and not any(map(alive, kids[:2])), [alive(k) for k in kids]); ok("but not the app opened from it", alive(second)); ok("nor any other", alive(b.pid) and all(map(alive, others)))
    time.sleep(1); ok("and says so", "ended" in look()["said"], look()["said"]); time.sleep(1.2); ok("it leaves the list", not entry(a.pid), entry(a.pid))
    ok("a single process", choose(f"w:{b.pid}")); key(RIGHT); ok("is chosen below its app", choose(f"c:{others[0]}"), look()["chosen"]); key(DEL, wait=1200); ok("ending it leaves the rest", [alive(p) for p in others] == [False, True] and alive(b.pid), [alive(p) for p in others])
    # With the mouse, from the menu. The window is in the middle of the screen.
    ok("chosen again", choose(f"w:{b.pid}")); l = look(); p = act("row", f"w:{b.pid}"); X, Y = act("corner")
    mouse(f"m {X + p[0] - 5} {Y + p[1]} w 60 m {X + p[0]} {Y + p[1]} w 80 d 273 w 40 u 273 w 400"); l = look(); ok("a right click opens its menu", l["menu"] and l["chosen"] == f"w:{b.pid}" and [m[0] for m in l["menu"]] == ["End Task", "End process", "Copy PID", "Open file location"], (l["menu"], l["chosen"])); shot("t-menu")
    if l["menu"] and l["chosen"] == f"w:{b.pid}":
        p = act("menu", "End Task"); mouse(f"m {X + p[0]} {Y + p[1]} w 100 d 272 w 40 u 272 w 1500"); b.poll(); ok("End Task ends it", not alive(b.pid) and not alive(others[1]), alive(b.pid)); ok("a row that ended stays while you point at it", any(r[10] for r in rows()) or not look()["still"])
    away()
    # The script itself: a number that now means another process
    s = subprocess.Popen(["sleep", "300"]); born = open(f"/proc/{s.pid}/stat").read().rsplit(")", 1)[1].split()[19]; run = lambda *x: subprocess.run([sys.executable, "-I", D + "/scripts/endtask.py", *x], capture_output=True, text=True).stdout.strip()
    run("only", f"{s.pid}@{int(born) - 1}"); ok("a reused number is left alone", alive(s.pid)); run(f"{s.pid}@{int(born) + 5}"); ok("for whole apps too", alive(s.pid)); run("only", str(q.pid)); run("only", "1"); ok("Slosh is never ended", alive(q.pid))
    run("only", f"{s.pid}@{born}"); s.poll(); ok("the right one is", not alive(s.pid))
    # What belongs to the desktop
    for pid, why in ((q.pid, "Slosh"), (1, "root")):
        act("find", str(pid)); time.sleep(.6); act("find", str(pid)); r = [x for x in rows() if x[7] == pid]; ok(f"{why} cannot be ended here", r and all(x[9] != 0 for x in r), r)
    act("clear")
    # A part of the system asks first. This one is ours, in the place where Plasma's services are.
    e = dict(os.environ, XDG_RUNTIME_DIR=f"/run/user/{os.getuid()}"); e.pop("DBUS_SESSION_BUS_ADDRESS", None)
    c = subprocess.Popen(["systemd-run", "--user", "--scope", "--quiet", "--collect", "--slice=session.slice", "sleep", "299"], env=e); time.sleep(3); mine(c.pid); r = next((x for x in rows() if x[7] == c.pid and not x[11]), None); ok("a service of the desktop is the system", r and r[2] == "system", r)
    if r:
        act("find", str(c.pid)); time.sleep(.6); choose(r[0].split("@")[0]); key(DEL, wait=600); l = look(); ok("it asks first", l["asking"] and alive(c.pid), (l["selected"], l["asking"])); shot("t-ask"); key(ESC); ok("Escape means no", not look()["asking"] and alive(c.pid))
        key(DEL, wait=500); key(ENTER, wait=1200); c.poll(); ok("Enter means yes", not alive(c.pid), look())
    for x in (b, c): x.poll() is None and x.kill()
    try: os.kill(second, 9)
    except OSError: pass

if PART == "rest":
    b = subprocess.Popen([sys.executable, __file__, "app", "Other"], stdout=subprocess.PIPE, text=True); others = list(map(int, b.stdout.readline().split())); mine(b.pid, *others); time.sleep(3)
    closed(); opened(); away(); l = look()
    for page in l["pages"]:
        act("page", page); time.sleep(1.4); p = look(); ok(f"page {page}", p["page"] == page and (page == "processes" or p["big"]), str(p["big"])[:200]); shot("t-" + re.sub(r"\W", "-", page))
    act("page", "processes"); time.sleep(1.5); ok("back on the list", len(rows()) > 20)
    pid = procs()["pid"]; act("minimize", "1"); time.sleep(1); ok("minimized it reads nothing", not procs()["running"] and not os.path.exists(f"/proc/{pid}"), procs()["running"]); call("slosh", "tasks"); time.sleep(2.5); ok("the shortcut brings it back, and it goes on", look() and look()["seen"] and procs()["running"] and len(rows()) > 20)
    put("tasksEvery", 500, 1.5); r = procs()["rounds"]; time.sleep(3); n = procs()["rounds"] - r; ok("refresh every half second", 5 <= n <= 7, n); put("tasksEvery", 1000)
    act("page", "memory"); time.sleep(.8); put("tasksPage", "last used"); closed(); ok("closed it reads nothing", not procs()["running"] and look() is None, look()); call("slosh", "tasks"); time.sleep(2); ok("opens where you left it", look()["page"] == "memory", look()["page"])
    put("ownTitlebar", False, 1.5); ok("with Plasma's titlebar", look()["open"]); shot("t-frame"); put("ownTitlebar", True, 1.5); put("tasksPage", "processes"); b.kill(); [os.kill(o, 9) for o in others if alive(o)]

if PART == "cost":
    def used(p): f = open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split(); return (int(f[11]) + int(f[12])) / os.sysconf("SC_CLK_TCK")
    def mem(): return sum(int(x.split()[1]) for x in open(f"/proc/{q.pid}/smaps_rollup") if x.startswith("Pss:")) // 1024
    def cpu(n=8): h = procs()["pid"]; a, b = used(q.pid), used(h) if h else 0; time.sleep(n); return round((used(q.pid) - a) * 100 / n, 1), round((used(h) - b) * 100 / n, 1) if h else 0
    put("statPins", ""); away(); time.sleep(2); o = cpu(), mem(); act("page", "cpu"); time.sleep(1); g = cpu(), mem(); act("minimize", "1"); time.sleep(1.5); m = cpu(), mem(); closed(); time.sleep(4); c = cpu(), mem()
    print("     (Slosh %, reader %), MB: list", o, " graph", g, " minimized", m, " closed", c); ok("cheap while open", o[0][0] < 12 and o[0][1] < 5, o); ok("and free when it cannot be seen", m[0][0] < 1.5 and c[0][0] < 1.5 and not m[0][1], (m, c))

log = open(S + "/mouse.txt").read(); bad = [x for x in log.splitlines() if re.search(r"WARN|ERROR|TypeError|ReferenceError", x) and not re.search(r"Qt 6\.12\.0|portal|bluez|qt\.qpa|connect pipewire", x)]; ok("no warnings", not bad, bad[:4])
q.terminate(); w.kill(); rat.kill(); sys.exit(bool(failures))
