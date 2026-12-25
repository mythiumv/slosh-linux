"""Alt+Tab. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/switcher.py [use|many]"
"""
import os, re
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def put(k, v, wait=.8): call("slosh", "set", k, json.dumps(v)); time.sleep(wait)
def kwin(key): return subprocess.run(["kreadconfig6", "--file", "kwinrc", "--group", "TabBox", "--key", key], capture_output=True, text=True).stdout.strip()
open(S + "/many.qml", "w").write('''import QtQuick
import QtQuick.Window
import QtQml
QtObject { id: root; property int want: Number(Qt.application.arguments[Qt.application.arguments.length - 1])
  property Timer one: Timer { interval: 90; repeat: true; running: root.all.count < root.want; onTriggered: names.append({}) }
  property ListModel names: ListModel { id: names }
  property Instantiator all: Instantiator { model: names
  Window { required property int index; visible: true; width: 420; height: 260; title: "W" + index; color: Qt.hsla(index / 7 % 1, 0.4, 0.4, 1)
    onActiveChanged: if (active) console.log("on " + title); onClosing: console.log("closed " + title) } } }''')
w.kill(); w.wait()
def windows(n):
    p = subprocess.Popen(["qml6", S + "/many.qml", "--", str(n)], env=dict(env, QT_QPA_PLATFORM="wayland"), stdout=subprocess.DEVNULL, stderr=open(S + "/many.txt", "w")); 
    for _ in range(60):
        time.sleep(.2)
        if len(re.findall(r"on W\d+", open(S + "/many.txt").read())) >= n: break
    time.sleep(.6); return p
def said(): return [m.split(" ", 1) for m in re.findall(r"(?:on|closed) W\d+", open(S + "/many.txt").read())]
def active(): return ([t for k, t in said() if k == "on"] or [""])[-1]
def closed(): return [t for k, t in said() if k == "closed"]
ALT, SHIFT, TAB, LEFT, RIGHT, DEL, ESC = 56, 42, 15, 105, 106, 111, 1
def order():        # The most recent first, as KWin keeps it
    out = []
    for k, t in reversed(said()):
        if k == "on" and t not in out and t not in closed(): out.append(t)
    return out
def card(i, n): total = n * 266 - 6 + 28; return (1920 - total) / 2 + 14 + 130 + 266 * i, 540
mouse("m 1800 100 w 200")
for _ in range(30):
    if kwin("LayoutName") == "slosh": break
    time.sleep(.2)
time.sleep(.5)
ok("Slosh's switcher is the one KWin uses", kwin("LayoutName") == "slosh" and kwin("HighlightWindows") == "false", (kwin("LayoutName"), kwin("HighlightWindows")))
mouse(f"h {ALT} w 30 k {TAB} w 400"); shot("s-none"); mouse(f"r {ALT} w 200"); ok("no windows at all is fine", q.poll() is None and st()["span"] == 1920)
PART = sys.argv[1] if len(sys.argv) > 1 else ""
if PART in ("", "use"):
    p = windows(5); a = order(); ok("five windows are open", len(a) == 5, a)
    mouse(f"h {ALT} w 30 k {TAB} w 700"); shot("s-five"); mouse(f"r {ALT} w 400"); ok("Alt+Tab goes to the one before", active() == a[1], (a, active()))
    a = order(); mouse(f"h {ALT} w 20 k {TAB} w 20 r {ALT} w 400"); ok("a quick tap does too", active() == a[1], (a, active()))
    a = order(); mouse(f"h {ALT} w 30 k {TAB} w 300 k {TAB} w 60 k {TAB} w 300 r {ALT} w 400"); ok("three Tabs go three back", active() == a[3], (a, active()))
    a = order(); mouse(f"h {ALT} w 30 h {SHIFT} w 20 k {TAB} w 400 r {SHIFT} w 30 r {ALT} w 400"); ok("with Shift it goes the other way", active() == a[-1], (a, active()))
    a = order(); mouse(f"h {ALT} w 30 k {TAB} w 400 k {RIGHT} w 80 k {RIGHT} w 80 k {LEFT} w 200 r {ALT} w 400"); ok("arrow keys move in it", active() == a[2], (a, active()))
    a = order(); mouse(f"h {ALT} w 30 k {TAB} w 400 k {LEFT} w 60 k {LEFT} w 200 r {ALT} w 400"); ok("and go around the end", active() == a[4], (a, active()))
    a = order(); mouse(f"h {ALT} w 30 k {TAB} w 400 k {ESC} w 200 r {ALT} w 400"); ok("Escape stays where you were", active() == a[0], (a, active()))
    x, y = card(3, 5); a = order(); mouse(f"m {x} {y} w 300 h {ALT} w 30 k {TAB} w 600 r {ALT} w 400"); ok("a mouse resting there does not choose", active() == a[1], (a, active()))
    a = order(); mouse(f"m 1800 100 w 100 h {ALT} w 30 k {TAB} w 500 m {x} {y} w 60 m {x+4} {y+4} w 40 m {x+8} {y+6} w 400"); shot("s-hover"); mouse(f"r {ALT} w 400"); ok("moving onto one chooses it", active() == a[3], (a, active()))
    x, y = card(4, 5); a = order(); mouse(f"m 1800 100 w 100 h {ALT} w 30 k {TAB} w 500 m {x} {y} w 60 d 272 w 40 u 272 w 500 r {ALT} w 300"); ok("a click goes there", active() == a[4], (a, active()))
    a = order(); x, y = card(2, 5); mouse(f"m 1800 100 w 100 h {ALT} w 30 k {TAB} w 500 m {x} {y} w 60 d 274 w 40 u 274 w 700"); shot("s-closed"); mouse(f"r {ALT} w 400"); ok("a middle click closes one", closed() == [a[2]], (a, closed()))
    a = order(); mouse(f"m 1800 100 w 100 h {ALT} w 30 k {TAB} w 400 k {DEL} w 600 r {ALT} w 400"); ok("Delete closes the chosen one", closed()[-1:] == [a[1]] and len(closed()) == 2, (a, closed()))
    put("switcherClose", False); a = order(); mouse(f"h {ALT} w 30 k {TAB} w 400 k {DEL} w 400 r {ALT} w 400"); ok("closing can be turned off", len(closed()) == 2, closed()); put("switcherClose", True)
    put("switcherStyle", "icons"); a = order(); mouse(f"h {ALT} w 30 k {TAB} w 600"); shot("s-icons"); mouse(f"r {ALT} w 400"); ok("the icons style switches as well", active() == a[1], (a, active()))
    put("switcherStyle", "previews"); p.kill(); p.wait(); time.sleep(.5)
if PART in ("", "many"):
    p = windows(30); a = order(); mouse(f"h {ALT} w 30 k {TAB} w 900"); shot("s-thirty"); mouse(" ".join(f"k {TAB} w 12" for _ in range(40)) + f" w 300 r {ALT} w 500"); ok("30 windows, 41 fast Tabs", len(a) == 30 and active() == a[41 % 30], (len(a), a[11:12], active()))
    put("panelColor", "#f2f0ec", 0); put("blobColor", "#d8d4cc", 0); put("textColor", "#1a1a1a", 0); put("switcherNames", False, 0); put("animations", False); mouse(f"h {ALT} w 30 k {TAB} w 700"); shot("s-look"); mouse(f"r {ALT} w 300")
    for _ in range(12): mouse(f"h {ALT} w 8 k {TAB} w 15 r {ALT} w 25")
    time.sleep(.5); ok("fast taps leave everything running", q.poll() is None and p.poll() is None and active() != "", active()); p.kill(); p.wait()
    put("switcherPeek", True, 1); ok("the peek setting reaches KWin", kwin("HighlightWindows") == "true", kwin("HighlightWindows")); put("switcherPeek", False, 1)
    old = json.load(open(os.environ["XDG_CONFIG_HOME"] + "/slosh/switcher-before")); put("switcher", False, 1.2); ok("off gives back what was there", old["LayoutName"] != "slosh" and kwin("LayoutName") == old["LayoutName"] and kwin("HighlightWindows") == old["HighlightWindows"], (kwin("LayoutName"), kwin("HighlightWindows")))
    put("switcher", True, 1.2); ok("on takes it again", kwin("LayoutName") == "slosh", kwin("LayoutName"))
    subprocess.run(["kwriteconfig6", "--file", "kwinrc", "--group", "TabBox", "--key", "LayoutName", "big_icons"]); put("textColor", "#ffffff", 1.2)
    ok("one picked in System Settings is left alone", kwin("LayoutName") == "big_icons" and call("slosh", "get", "switcher") == "false", (kwin("LayoutName"), call("slosh", "get", "switcher")))
bad = sorted({l.strip()[:300] for l in open(os.environ["XDG_RUNTIME_DIR"] + "/kwin.log", errors="replace") if "tabbox/slosh" in l or "failed to load" in l}); ok("KWin has no complaints about it", not bad, bad[:6])
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon", l, re.I)}); ok("no warnings", not bad, bad[:6])
q.terminate(); rat.kill()
sys.exit(bool(failures))
