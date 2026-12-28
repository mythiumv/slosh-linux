"""Hovers and clicks the bar with a virtual mouse. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/mouse.py"
"""
import json, os, subprocess, sys, tempfile, time

if os.environ.get("WAYLAND_DISPLAY") != "slosh-test" and "slosh-test" not in os.listdir(os.environ["XDG_RUNTIME_DIR"]):
    sys.exit("Run this through nested.sh, or it moves your own mouse.")
D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = tempfile.mkdtemp(prefix="slosh-mouse-")
os.mkdir(S + "/cfg")
subprocess.run(["gcc", "-o", S + "/mouse", D + "/tests/mouse.c", "-lwayland-client", "-lm"], check=True)
failures = 0
env=dict(os.environ, SLOSH_TEST="1", SLOSH_CONFIG=S+"/cfg", QT_FORCE_STDERR_LOGGING="1")
open(S+"/cfg/config.json","w").write('{"values":{"edge":"bottom"}}')
q=subprocess.Popen(["qs","-p",D],env=env,stdout=open(S+"/mouse.txt","w"),stderr=subprocess.STDOUT)
w=subprocess.Popen(["qml6",D+"/tests/window.qml"]); time.sleep(4)
def call(t,*a): return subprocess.run(["qs","-p",D,"ipc","call",t,*map(str,a)],env=env,capture_output=True,text=True).stdout.strip()
def st(): return json.loads(call("probe","state"))
rat=subprocess.Popen([S+"/mouse"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True,bufsize=1)
def mouse(s): rat.stdin.write(s+" e 0\n"); rat.stdin.flush(); rat.stdout.readline()
def ok(n,c,x=""):
    global failures
    failures += not c
    print("ok  " if c else "FAIL",n,"" if c else x,flush=True)
Y=1080-30
# Where the settings window's list has each page, and how tall it is there
PAGES = [["look", "motion", "walls"], ["layout", "bar", "apps", "system", "clock", "custom"], ["lab", "media"], ["quick", "stats", "tasks", "clips", "switcher", "snap"], ["keys", "actions"], ["profiles"]]
ORDER = sum(PAGES, [])
def spot(page):
    i = next(i for i, c in enumerate(PAGES) if page in c); many = len(PAGES[i]) > 1
    return i * 40 + (40 + PAGES[i].index(page) * 34 if many else 0), 32 if many else 36
pills=st()["pills"]; start=pills[0]["start"]+24
mouse(f"m 900 400 w 200 m {start} {Y} w 900"); s=st()
ok("hover Start moves the blob", s["aimed"]["a"]<=start<=s["aimed"]["b"] and abs(s["bl"]-s["aimed"]["a"])<1, s)
clock=1920-60
mouse(f"m {clock} {Y} w 120"); a=st(); ok("a quick pass does not launch yet", not a["aimed"]["end"], a["aimed"])
mouse("m 700 500 w 700")
mouse(f"m {clock} {Y} w 1500"); s=st(); ok("staying slingshots to the other side", s["aimed"]["end"] and s["aimed"]["a"]<=clock<=s["aimed"]["b"], s)
stats0=next(p for p in pills if p["side"]=="end")["start"]
def route(x,y=Y):   # Whether it left the screen on the way
    call("probe","record"); mouse(f"m {x} {y} w 1300"); f=json.loads(call("probe","recorded")); return any(min(s["blob"])<-20 or max(s["blob"])>1940 for s in f)
mouse(f"m {start} {Y} w 1300"); ok("a long way goes around", route(clock)); s=st()
call("slosh","set","sideMargin","250"); mouse("m 900 400 w 1200"); app=json.loads(call("probe","apps"))[-1][1]; mouse(f"m {app} {Y} w 1300")
near=next(p for p in st()["pills"] if p["side"]=="end"); near=near["start"]+near["length"]/2
ok("a shorter one goes straight across", near-app<1280 and not route(near) and st()["aimed"]["end"], (app,near,st()["aimed"])); ok("and back", not route(app) and not st()["aimed"]["end"])
call("slosh","set","sideMargin","12")
mouse("m 900 400 w 1500"); s=st(); ok("leaving sends it home", not s["aimed"]["end"], s["aimed"])
def click(x,y,b=0x110): mouse(f"m {x} {y} w 300 d {b} w 60 u {b} w 700")
click(start,Y); ok("click Start opens the launcher", st()["sheet"]=="launcher", st()["sheet"])
click(1500,300); ok("click outside closes it", st()["sheet"]=="", st()["sheet"])
stats=next(p for p in pills if p["side"]=="end"); sx=stats["start"]+60
click(sx,Y); ok("click telemetry opens it", st()["sheet"]=="telemetry", st()["sheet"])
click(sx,Y); ok("second click closes it", st()["sheet"]=="", st()["sheet"])
click(start,Y,0x111); time.sleep(.5)
call("slosh","close"); time.sleep(.5)
click(960,1080-90); ok("clicks above the bar reach what is behind", st()["sheet"]=="")
call("slosh","set","hide",'"auto-hide"'); mouse("m 900 400 w 1500"); ok("auto-hides", st()["hidden"])
mouse("m 900 1079 w 700"); ok("touching the edge brings it back", not st()["hidden"])
call("slosh","set","hide",'"always"')
for e,x,y in (("left",30,40),("right",1890,40),("top",40,30)):
    call("slosh","set","edge",json.dumps(e)); time.sleep(1.2); mouse(f"m 900 500 w 300 m {x} {y} w 900"); s=st(); at=y if e!="top" else x
    ok(f"hover works on the {e} edge", s["aimed"] and s["aimed"]["a"]<=at<=s["aimed"]["b"], s["aimed"])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
