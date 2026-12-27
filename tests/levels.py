"""The volume and brightness popup, on a sound server and with a screen of its own. Only through nested.sh:
tests/nested.sh 1 "python3 $PWD/tests/levels.py"
"""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(HERE + "/lab.py").read().split("# The visualizer's helper")[0])
# A made-up monitor, before Slosh asks for it
screen = bg("python3", "-c", '''
import gi, sys, threading
from gi.repository import Gio, GLib
X = """<node><interface name="org.kde.ScreenBrightness"><property name="DisplaysDBusNames" type="as" access="read"/><signal name="BrightnessChanged"><arg type="s"/><arg type="i"/><arg type="s"/><arg type="s"/></signal></interface>
<interface name="org.kde.ScreenBrightness.Display"><property name="Brightness" type="i" access="read"/><property name="MaxBrightness" type="i" access="read"/></interface></node>"""
i = Gio.DBusNodeInfo.new_for_xml(X).interfaces; at = "/org/kde/ScreenBrightness"
b = Gio.bus_get_sync(Gio.BusType.SESSION)
get = lambda c, s, p, i, k: {"DisplaysDBusNames": GLib.Variant("as", ["display0"]), "Brightness": GLib.Variant("i", 5000), "MaxBrightness": GLib.Variant("i", 10000)}[k]
b.register_object(at, i[0], None, get, None); b.register_object(at + "/display0", i[1], None, get, None)
Gio.bus_own_name_on_connection(b, "org.kde.ScreenBrightness", 0, None, None)
def read():
    for l in sys.stdin: GLib.idle_add(lambda v=int(l): b.emit_signal(None, at, "org.kde.ScreenBrightness", "BrightnessChanged", GLib.Variant("(siss)", ("display0", v, "", ""))) and False)
threading.Thread(target=read, daemon=True).start(); GLib.MainLoop().run()
''', stdin=subprocess.PIPE, text=True); time.sleep(1)
exec(open(HERE + "/mouse.py").read().split("pills=st()")[0].replace("__file__", "HERE + '/x.py'", 1))
SHOT = os.environ.get("SHOTS")
def look():     # Nothing at all while it is off
    r = call("probe", "part", "level"); return json.loads(r) if r.startswith("{") else None
def plasma(): return sh("kreadconfig6", "--file", "plasmarc", "--group", "OSD", "--key", "Enabled").strip()
def vol(v, wait=.6): sh("wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", str(v)); time.sleep(wait)
def on(v): call("slosh", "set", "levels", json.dumps(v)); time.sleep(2)
def near(a, b): return abs(a - b) < .02
vol(.5); ok("off by default, and Plasma keeps its own", look() is None and plasma() == "")
on(True); ok("on, Plasma's makes way", plasma() == "false", plasma()); ok("and nothing shows yet", not look()["visible"], look())
vol(.3); l = look(); ok("louder or quieter shows it", l["open"] and l["now"]["name"] == "volume" and l["now"]["text"] == "30%" and near(l["now"]["value"], .3), l)
if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", SHOT + "/level.png"], capture_output=True)
time.sleep(2.2); ok("then it goes away", not look()["visible"], look())
sh("wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "1"); time.sleep(.6); l = look(); ok("muting shows it", l["open"] and l["now"]["off"] and l["now"]["text"] == "Muted" and near(l["filled"], 0), l)
if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", SHOT + "/muted.png"], capture_output=True)
sh("wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"); time.sleep(.3)
sh("wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "1"); time.sleep(.6); l = look(); ok("and the microphone", l["now"]["name"] == "microphone" and l["now"]["off"], l)
screen.stdin.write("8000\n"); screen.stdin.flush(); time.sleep(.6); l = look(); ok("and brightness", l["now"]["name"] == "brightness" and l["now"]["text"] == "80%", l)
dice = random.Random(3)
for _ in range(60): vol(dice.choice([0, .02, 1, dice.random()]), dice.random() * .06)
vol(1, .9); l = look(); ok("60 wild changes end at the right place", l["open"] and near(l["filled"], 1), l)
if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", SHOT + "/full.png"], capture_output=True)
time.sleep(1.8); ok("and it still goes away", not look()["visible"], look())
n = look()["serial"]; call("slosh", "quick"); time.sleep(.4); vol(.4); ok("not while quick settings show the same", look()["serial"] == n, look()); call("slosh", "close"); time.sleep(.4)
for e in ("top", "left", "right", "bottom"):
    call("slosh", "set", "edge", json.dumps(e)); time.sleep(.8); vol(.2 if look()["now"]["text"] != "20%" else .6); ok(f"works with the bar on the {e}", look()["open"], look())
# Another device brings its own volume along
time.sleep(1.8); sh("wpctl", "set-default", next(str(o["id"]) for o in json.loads(sh("pw-dump")) if o.get("info", {}).get("props", {}).get("node.name") == "real_b")); time.sleep(.9); ok("a new device is not a change", not look()["open"], look())
on(False); ok("off, and Plasma's is back as it was", look() is None and plasma() == "", plasma())
sh("kwriteconfig6", "--file", "plasmarc", "--group", "OSD", "--key", "Enabled", "--type", "bool", "false"); on(True); on(False); ok("someone who had it off keeps it off", plasma() == "false", plasma())
log = open(S + "/mouse.txt").read(); ok("no complaints", not re.search(r"TypeError|ReferenceError|Unable to assign", log), log[-800:])
q.terminate(); w.kill(); rat.kill(); screen.kill()
for p in server: p.kill()
sys.exit(bool(failures))
