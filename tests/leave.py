"""The logout screen, and the helper Plasma asks for it. Nothing is really done. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/leave.py screen"    or leaving, helper, stuck, rough
"""
import os, re, sys
if sys.argv[1:] == ["rough"]:   # A wallpaper of Plasma's own kind: a folder with a picture for each size
    C = os.environ["XDG_CONFIG_HOME"]; P = C + "/wall 100%/contents/images"; os.makedirs(P)
    for n in ("640x360", "1920x1080"): os.system(f"ffmpeg -v error -f lavfi -i color=red:s={n} -frames:v 1 '{P}/{n}.png'")
    open(C + "/plasma-org.kde.plasma.desktop-appletsrc", "w").write(f"[Containments][1][Wallpaper][org.kde.image][General]\nImage={C}/wall 100%/\n")
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def until(f, s):
    end = time.time() + s
    while not f() and time.time() < end: time.sleep(.2)
    return f()
def look(): return json.loads(call("probe", "part", "power"))
def ran(): return json.loads(call("probe", "tiles"))["ran"]
def show(): call("slosh", "power"); time.sleep(1.2)
def row(name): l = look(); return f"{l['x'] + 200} {l['y'] + (l['rows'].index(name) + .45) * l['step']}"
def go(name): mouse(f"m {row(name)} w 400 d 272 w 60 u 272 w 200")
UP, DOWN, ENTER, ESC = 103, 108, 28, 1
part = sys.argv[1] if len(sys.argv) > 1 else ""
if part in ("", "screen"):
    mouse("m 1500 900 w 300"); show(); l = look(); names = l["rows"]
    ok("it opens on Continue", st()["sheet"] == "power" and l["index"] == 0 and names[0] == "Continue", l)
    ok("with everything on it", [n for n in names if n not in ("Sleep", "UEFI firmware settings")] == ["Continue", "Lock", "Log out", "Restart", "Shut down"], names)
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", SHOT + "/leave.png"], capture_output=True)
    mouse(f"k {ENTER} w 500"); ok("Enter goes back and does nothing", st()["sheet"] == "" and ran() == [], ran())
    show(); mouse(f"k {DOWN} w 200 k {DOWN} w 200"); ok("arrows move", look()["index"] == 2); mouse(f"k {UP} w 100 k {UP} w 100 k {UP} w 300"); ok("and go round", look()["index"] == len(names) - 1, look())
    mouse(f"k {ESC} w 500"); ok("Esc closes it", st()["sheet"] == "" and ran() == [])
    show(); mouse("m 1500 900 w 100 d 272 w 60 u 272 w 500"); ok("so does a click beside it", st()["sheet"] == "" and ran() == [])
    show(); go("Lock"); ok("Lock locks", st()["sheet"] == "" and ran()[-1:] == ["loginctl lock-session"], ran())
    if "Sleep" in names: show(); go("Sleep"); ok("Sleep sleeps", ran()[-1] == "systemctl suspend", ran())
    had = len(ran()); show(); go("Shut down"); mouse(f"k {ESC} w 1200"); ok("Esc still stops it while the blob grows", len(ran()) == had and st()["sheet"] == "", ran())
if part in ("", "leaving"):
    show(); names = look()["rows"]; call("slosh", "close"); time.sleep(.5); bios = "UEFI firmware settings" in names
    for name, method, flag in (("Log out", "logout", None), ("Restart", "logoutAndReboot", "false"), ("UEFI firmware settings", "logoutAndReboot", "true"), ("Shut down", "logoutAndShutdown", "false")):
        if name not in names: continue
        had = len(ran()); show(); go(name); time.sleep(.8); new = ran()[had:]
        ok(name + " asks Plasma, once", len(new) == 1 and new[0].endswith("org.kde.Shutdown " + method), new)
        ok("  and is right about the BIOS", ("SetRebootToFirmwareSetup b " + flag in new[0]) if bios and flag else "Firmware" not in new[0], new)
        ok("  and fills the screen", look()["swell"] == 1 and st()["sheet"] == "power", look()); ok("  and makes way when nothing comes of it", until(lambda: st()["sheet"] == "", 15))
    call("slosh", "set", "animations", "false"); show(); had = len(ran()); go("Log out"); ok("works without animations", len(ran()) == had + 1); call("slosh", "close"); call("slosh", "set", "animations", "true")


# The helper: a fake Slosh that answers or not, and a fake screen of Plasma's
if part in ("", "helper"):
    subprocess.run(["gcc", "-O2", "-o", S + "/leave", D + "/paste/leave.c", "-lsystemd"], check=True)
    os.mkdir(S + "/bin")
    def fake(path, text): open(path, "w").write("#!/bin/sh\n" + text); os.chmod(path, 0o755)
    fake(S + "/plasma", f"echo started >> {S}/plasma.txt; exec {S}/stand-in\n")
    src = open(D + "/paste/leave.c").read()
    open(S + "/stand-in.c", "w").write(src[:src.index("    sd_bus_flush(b);")] + f'    sd_bus_flush(b); FILE *f = fopen("{S}/plasma.txt", "a"); fprintf(f, "%s\\n", asked); return 0;\n}}\n')
    subprocess.run(["gcc", "-o", S + "/stand-in", S + "/stand-in.c", "-lsystemd"], check=True)
    def helper(answer, method):
        fake(S + "/bin/qs", f'echo "$*" >> {S}/slosh.txt; {answer}\n')
        for f in ("slosh", "plasma"): open(f"{S}/{f}.txt", "w").close()
        p = subprocess.Popen([S + "/leave", S + "/plasma"], env=dict(os.environ, PATH=S + "/bin:" + os.environ["PATH"])); time.sleep(.5)
        r = subprocess.run(["busctl", "--user", "call", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt", method], capture_output=True, text=True); p.wait(10); time.sleep(.3)
        return r.returncode, open(S + "/slosh.txt").read().strip(), open(S + "/plasma.txt").read().split()
    r = helper("echo power", "promptAll"); ok("Plasma's question opens Slosh's screen", r == (0, "-c slosh ipc call slosh power", []), r)
    for method in ("promptAll", "promptShutDown"): r = helper("exit 255", method); ok(f"without Slosh, Plasma's own gets {method}", r[2] == ["started", method], r)
    r = helper("echo Function not found", "promptAll"); ok("or when it does not know the command", r[2] == ["started", "promptAll"], r)
    r = helper("sleep 9", "promptAll"); ok("also when Slosh hangs", r[2] == ["started", "promptAll"], r)
    said = [call("slosh", "power"), call("slosh", "power")]; ok("the real Slosh answers what the helper waits for", said == ["power", "closed"], said)
# A window that will not close. Only KWin's half of a logout is asked for, so nothing can end.
if part == "stuck":
    open(S + "/no.qml", "w").write('import QtQuick\nWindow { visible: true; width: 300; height: 200; title: "Unsaved"; onClosing: c => c.accepted = false }')
    def ask(): return subprocess.Popen(["busctl", "--user", "--timeout=40", "call", "org.kde.KWin", "/Session", "org.kde.KWin.Session", "closeWaylandWindows"], stdout=subprocess.PIPE, text=True)
    def came(): return until(lambda: look()["stuck"] and look()["swell"] == 1, 14)
    LEFT = 105; w.kill(); no = subprocess.Popen(["qml6", S + "/no.qml"]); time.sleep(1.5); call("slosh", "set", "noticeQuiet", "true")
    a = ask(); ok("an app that stays open brings up the screen by itself, even with Do not disturb", came() and st()["sheet"] == "power", look()); l = look()
    ok("  with that app on it, and no notification", l["open"] == 1 and json.loads(call("probe", "notices")) == [], l)
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", SHOT + "/stuck.png"], capture_output=True)
    mouse(f"k {LEFT} w 200"); ok("  arrows go to Cancel", not look()["anyway"]); mouse(f"k {ENTER} w 500"); ok("  which calls it off", a.communicate(timeout=5)[0].strip() == "b false" and st()["sheet"] == "", st()["sheet"])
    show(); go("Restart"); time.sleep(.8); a = ask(); time.sleep(5); ok("Restart keeps the screen while it waits", st()["sheet"] == "power" and not look()["stuck"], look())
    ok("  then says what is open", came() and look()["going"] == "Restart", look()); mouse(f"k {ENTER} w 500"); ok("  and Enter goes on anyway", a.communicate(timeout=5)[0].strip() == "b true" and st()["sheet"] == "power", st()["sheet"]); call("slosh", "close")
    a = ask(); came(); mouse(f"k {ESC} w 500"); ok("Esc calls it off too", a.communicate(timeout=5)[0].strip() == "b false" and st()["sheet"] == "", st()["sheet"])
    a = ask(); came(); no.kill(); ok("closing the app goes on by itself", a.communicate(timeout=5)[0].strip() == "b true" and st()["sheet"] == "power" and not look()["stuck"], look())
    log = open(S + "/mouse.txt").read(); ok("no complaints", not re.search(r"TypeError|ReferenceError|Unable to assign|Binding loop", log), log[-600:])
if part == "rough":
    import random
    dice = random.Random(int(os.environ.get("SEED", 5))); show(); l = look(); ok("a wallpaper folder gives its largest picture", l["paper"][0].endswith("1920x1080.png") and l["paper"][1], l["paper"]); call("slosh", "close")
    def mem(): return int(open(f"/proc/{q.pid}/statm").read().split()[1]) * 4 // 1024
    def cpu():
        t = lambda: sum(map(int, open(f"/proc/{q.pid}/stat").read().rsplit(")", 1)[1].split()[11:13]))
        a = t(); time.sleep(3); return (t() - a) / 3      # Ticks are hundredths of a second
    for _ in range(5): show(); call("slosh", "close"); time.sleep(.4)
    before = mem()
    wild = dict(speed=[.25, 1, 3], bounce=[0, 45, 90], blobInset=[0, 4, 20], blobThin=[0, 60], blobLead=[10, 300], corner=[0, 60], goo=[0, 6, 12], borderWidth=[0, 4], fontScale=[.7, 1.6], animations=[True, False], press=[0, 5], edge=["top", "bottom", "left"])
    for i in range(130):        # Never Enter, and clicks only beside the list
        k = dice.random()
        if k < .45: call("slosh", dice.choice(["power", "power", "power", "quick", "launcher", "close", "emoji"]))
        elif k < .75: mouse(" ".join(f"k {dice.choice([UP, DOWN, 15])} w {dice.randrange(30)}" for _ in range(dice.randrange(1, 9))))
        elif k < .85: mouse(f"k {ESC}")
        elif k < .93: mouse(f"m {dice.randrange(100, 500)} {dice.randrange(100, 760)} w 20")
        else: key = dice.choice(list(wild)); call("slosh", "set", key, json.dumps(dice.choice(wild[key])))
    ok("130 wild moves do not end it", q.poll() is None); ok("and nothing was locked, ended or shut down", not [r for r in ran() if re.search("Shutdown|lock-session|suspend", r)], ran())
    call("slosh", "close"); call("probe", "raw", '{"values":{"edge":"bottom"}}'); mouse("m 1500 500 w 900"); show(); l = look(); ok("it still opens on Continue, and rests", st()["sheet"] == "power" and l["index"] == 0 and not l["moving"], l)
    c = cpu(); ok("open and still, it costs nothing", c < 2, c); call("slosh", "close"); time.sleep(1); c = cpu(); ok("nor when closed", c < 2, c)
    ok("and memory stays put", mem() - before < 40, (before, mem()))
    log = open(S + "/mouse.txt").read(); ok("no complaints", not re.search(r"TypeError|ReferenceError|Unable to assign|Binding loop", log), log[-600:])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
