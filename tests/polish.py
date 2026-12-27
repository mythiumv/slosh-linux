"""The settings titlebar, tray popup and clear Start. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/polish.py [picture.png ...]"
"""
import os, re
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def click(x, y, wait=700, b=272): mouse(f"m {x} {y} w 80 d {b} w 40 u {b} w {wait}")
def drag(x, y, dx, dy): mouse(f"m {x} {y} w 80 d 272 w 40 " + " ".join(f"m {x+dx*i/10} {y+dy*i/10} w 25" for i in range(1, 11)) + " u 272 w 500")
def win(): return json.loads(call("probe", "window") or "null")
def bus(*a): return json.loads(subprocess.run(["busctl", "--user", "--json=short", "call", "org.kde.KWin", *a], capture_output=True, text=True).stdout or "{}")
def box():
    for m in bus("/WindowsRunner", "org.kde.krunner1", "Match", "s", "Slosh settings")["data"][0]:
        i = bus("/KWin", "org.kde.KWin", "getWindowInfo", "s", m[0].split("_", 1)[1])["data"][0]
        if i["caption"]["data"] == "Slosh settings": return [round(i[k]["data"]) for k in ("x", "y", "width", "height")] + [i["minimized"]["data"]]
def lit(n):
    """Counts pixels lighter than the popup itself, which must hold icons the first time it opens"""
    if not SHOT: return
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{SHOT}/{n}.png", "-vf", "crop=230:54:1660:960,format=gray", "-f", "rawvideo", "-"], capture_output=True).stdout
    ok("the icons are there the first time", sum(v > 110 for v in raw) > 200, sum(v > 110 for v in raw))
def start(): return [p for p in st()["pills"] if p["side"] == "start"][0]
time.sleep(1)
# Titlebar
call("slosh", "settings"); time.sleep(1.5); shot("p-settings"); x, y, wide, tall, _ = box()
ok("the window has no frame from Plasma", wide == win()["w"] and tall == win()["h"], (box(), win()))
drag(x + 400, y + 24, 150, 70); b = box(); ok("dragging the titlebar moves it", abs(b[0] - x - 150) < 20 and abs(b[1] - y - 70) < 20 and b[2:4] == [wide, tall], ((x, y), b)); x, y = b[:2]
drag(x + wide - 3, y + tall - 3, 80, 40); b = box(); ok("dragging a corner resizes it", abs(b[2] - wide - 80) < 20 and abs(b[3] - tall - 40) < 20, b); wide, tall = b[2:4]
drag(x + 2, y + 300, -60, 0); b = box(); ok("so does the left edge", abs(b[2] - wide - 60) < 20, (wide, b)); x, y, wide, tall, _ = b
mouse(f"m {x+400} {y+24} w 60 d 272 w 20 u 272 w 60 d 272 w 20 u 272 w 700"); ok("double click maximizes", win()["big"], win()); shot("p-big")
b = box(); click(b[0] + b[2] - 60, b[1] + 24); ok("the button restores it", not win()["big"] and box()[2] == wide, (win(), box(), wide))
x, y, wide, tall, _ = box(); click(x + 60, y + 102 + 40 + 3 * 34 + 6 + 18); ok("clicks below still reach the page list", call("probe", "page") == "layout", call("probe", "page"))
click(x + wide - 94, y + 24); ok("minimizes", box()[4], box())
call("probe", "gesture", call("probe", "find", "Slosh settings"), "left"); time.sleep(.7); ok("and comes back from the bar", not box()[4], box())
x, y, wide, tall, _ = box(); click(x + wide - 26, y + 24); ok("closes", win() is None, win())
call("slosh", "set", "titleButtons", '"left"'); call("slosh", "settings"); time.sleep(1); shot("p-left"); b = box(); click(b[0] + 26, b[1] + 24); ok("closes with buttons on the left", win() is None, win())
call("slosh", "settings"); time.sleep(1); call("slosh", "set", "ownTitlebar", "false"); time.sleep(.8); b = box(); ok("Plasma's titlebar can come back", b[3] > win()["h"], (b, win())); shot("p-plasma")
call("slosh", "set", "ownTitlebar", "true"); time.sleep(.8); b = box(); ok("and go again", b[3] == win()["h"], (b, win())); call("slosh", "close"); time.sleep(.5)
# Tray
log = open(S + "/tray.txt", "w")
icons = subprocess.Popen(["qml6", "--apptype", "widget", D + "/tests/tray.qml", "--", *sys.argv[1:]], env=dict(env, QT_QPA_PLATFORM="wayland"), stdout=log, stderr=log); time.sleep(2.5)
at = json.loads(call("probe", "where", "Hidden icons")); click(at, Y); mouse(f"m {at} {Y-72} w 300"); shot("p-tray"); lit("p-tray"); call("slosh", "close"); time.sleep(.4)
call("slosh", "set", "trayStyle", '"original"'); call("slosh", "set", "grayscale", "false"); click(at, Y); shot("p-tray-color"); call("slosh", "close"); call("slosh", "set", "grayscale", "true"); call("slosh", "set", "trayStyle", '"one color"')
# Start without background
w.kill(); icons.kill(); mouse("m 900 400 w 300"); time.sleep(1); call("slosh", "set", "startClear", "true"); time.sleep(1); shot("p-clear")
def drawn(): return json.loads(call("probe", "blob"))
ok("clear Start: no blob at rest", drawn()[1] - drawn()[0] < 2, drawn())
mouse(f"m {start()['start'] + 22} {Y} w 700"); ok("the blob comes on hover", drawn()[1] - drawn()[0] > 20, drawn()); shot("p-clear-hover")
mouse("m 900 400 w 900"); ok("and leaves again", drawn()[1] - drawn()[0] < 2, drawn())
click(start()["start"] + 22, Y); ok("and it still opens the launcher", st()["sheet"] == "launcher", st()["sheet"]); call("slosh", "close")
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon|Unable to create pixmap for tray icon", l, re.I)})
ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill(); icons.kill()
sys.exit(bool(failures))
