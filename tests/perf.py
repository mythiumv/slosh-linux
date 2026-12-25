"""CPU and memory of the bar in every state. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/perf.py [states|growth|switcher]"
SLOSH_DIR measures another copy, to compare. Numbers depend on the computer, so only what must be still is checked.
"""
import os
source = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0]
exec(source.replace("D = os.path", "HERE = os.path.dirname(os.path.abspath(__file__)); D = os.environ.get('SLOSH_DIR') or os.path", 1).replace('D+"/tests/', 'HERE+"/').replace('D + "/tests/', 'HERE + "/'))
T = os.sysconf("SC_CLK_TCK"); pid = q.pid
def used():
    f = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split(); n = 0
    for t in os.listdir(f"/proc/{pid}/task"): n += sum(int(l.split()[1]) for l in open(f"/proc/{pid}/task/{t}/status") if "ctxt" in l)
    return (int(f[11]) + int(f[12])) / T, n
def pss(p=None):
    # KWin keeps its map to itself, so for that it is the resident size
    if open(f"/proc/{p or pid}/comm").read().strip() == "kwin_wayland": return int(open(f"/proc/{p or pid}/statm").read().split()[1]) * os.sysconf("SC_PAGE_SIZE") / 2**20
    return int(next(l for l in open(f"/proc/{p or pid}/smaps_rollup") if l.startswith("Pss:")).split()[1]) / 1024
def put(k, v, wait=.3): call("slosh", "set", k, json.dumps(v)); time.sleep(wait)
got = {}
def measure(name, during=None, d=3.5, wait=1.2):
    time.sleep(wait); a = used(); t = time.time()
    while time.time() - t < d: during() if during else time.sleep(.1)
    b = used(); d = time.time() - t; got[name] = [round(100 * (b[0] - a[0]) / d, 2), round((b[1] - a[1]) / d), round(pss(), 1)]
    print(f"     {name:28} {got[name][0]:6.2f} % cpu {got[name][1]:6} wakeups/s {got[name][2]:7.1f} MB", flush=True)
part = sys.argv[1] if len(sys.argv) > 1 else "states"
put("superKeys", False); put("clockSeconds", False); time.sleep(3)
if part == "states":
    # With nothing to show there is nothing to draw
    def still(name):
        old = call("slosh", "get", "statPins"); put("statPins", ""); measure(name + ", no stats", wait=2); put("statPins", json.loads(old), 1)
        ok(name + " draws nothing", got[name + ", no stats"][1] < 60, got[name + ", no stats"])
    measure("idle", d=6); still("idle")
    sweep = lambda: mouse(" ".join(f"m {x} {Y} w 12" for x in [*range(20, 520, 8), *range(520, 20, -8)]))
    measure("moving over the apps", sweep, d=5); measure("resting on an app", wait=1.5)
    mouse("m 900 300 w 300"); measure("idle after hovering", d=5, wait=2)
    for panel in ("search", "launcher", "quick", "telemetry"):
        call("slosh", panel); measure(panel + " open"); call("slosh", "close"); time.sleep(.3)
    call("slosh", "settings"); measure("settings open"); call("slosh", "settings"); measure("idle after all of it", d=5, wait=2); still("idle after all of it")
    sys.path.insert(0, HERE)
    song = subprocess.Popen([sys.executable, HERE + "/song.py", "perf:Song:Playing"], stdin=subprocess.PIPE, env=dict(env, SONG_ART="file://" + D + "/icons/slosh.svg"), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1.5); print("    ", call("probe", "media"))
    measure("music playing", d=5); put("mediaSpin", False); measure("music, no spinning"); song.kill()
elif part == "switcher":      # KWin draws it, so this one looks at KWin
    pid = next(int(p) for p in os.listdir("/proc") if p.isdigit() and open(f"/proc/{p}/comm").read().strip() == "kwin_wayland" and open(f"/proc/{p}/cgroup").read() == open("/proc/self/cgroup").read())
    put("statPins", ""); more = [subprocess.Popen(["qml6", HERE + "/window.qml"]) for _ in range(5)]; time.sleep(3)
    measure("kwin idle", d=5); a = got["kwin idle"]
    measure("Alt+Tab, going round", lambda: mouse("h 56 " + "k 15 w 120 " * 6 + "r 56 w 200"), d=5)
    measure("kwin idle after", d=5, wait=3); b = got["kwin idle after"]; ok("nothing keeps drawing after Alt+Tab", b[0] <= a[0] + 0.6 and b[1] < a[1] + 60, (a, b))
    for _ in range(25): mouse("h 56 k 15 w 90 k 15 w 90 r 56 w 60")
    measure("after 25 more", d=2, wait=2); ok("and it does not grow", got["after 25 more"][2] < b[2] + 15, (b, got["after 25 more"])); [m.kill() for m in more]
else:
    measure("start", d=1); subprocess.run([sys.executable, os.environ["MAPS"], str(pid), "7"]) if "MAPS" in os.environ else None; first = pss(); trail = []
    for round_ in range(4):
        for i in range(8):
            for panel in ("search", "launcher", "quick", "telemetry"): call("slosh", panel); time.sleep(.12)
            call("slosh", "close"); mouse(" ".join(f"m {x} {Y} w 8" for x in range(20, 520, 25)))
        call("slosh", "settings"); time.sleep(.5); call("slosh", "settings"); time.sleep(1); trail.append(round(pss(), 1))
    print("     memory after each round", round(first, 1), trail, flush=True); got["growth"] = trail; subprocess.run([sys.executable, os.environ["MAPS"], str(pid), "12"]) if "MAPS" in os.environ else None
print("JSON", json.dumps(got)); q.terminate(); w.kill(); rat.kill(); sys.exit(bool(failures))
