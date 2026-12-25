"""Tries to break a running Slosh. Uses its own settings folder.
Usage: python3 stress.py [seed] [looks|data|windows]"""
import json, os, random, re, shutil, signal, subprocess, sys, tempfile, time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 1
part = sys.argv[2] if len(sys.argv) > 2 else ""
rnd = random.Random(seed)
cfg = tempfile.mkdtemp(prefix="slosh-stress-")
env = dict(os.environ, SLOSH_CONFIG=cfg, SLOSH_TEST="1", QT_FORCE_STDERR_LOGGING="1")
failures = []


def start(name="log"):
    log = open(f"{cfg}/{name}.txt", "w")
    p = subprocess.Popen(["qs", "-p", HERE], env=env, stdout=log, stderr=log)
    for _ in range(50):
        time.sleep(0.1)
        if call("probe", "state", quiet=True).startswith('{"span'):
            return p
    failures.append(f"did not start ({name})")
    return p


def call(target, *args, quiet=False):
    r = subprocess.run(["qs", "-p", HERE, "ipc", "call", target, *map(str, args)], env=env, capture_output=True, text=True)
    if r.returncode and not quiet:
        failures.append(f"call {args}: {(r.stderr or r.stdout).strip()[:200]}")
    return r.stdout.strip()


def put(key, value):
    return call("slosh", "set", key, json.dumps(value))


def state():
    return json.loads(call("probe", "state") or "{}")


def check(name, ok, extra=""):
    print(("ok   " if ok else "FAIL ") + name + (f"  {extra}" if extra and not ok else ""), flush=True)
    if not ok:
        failures.append(name)


def settled(name):
    for _ in range(50):
        s = state()
        if s and not s["moving"] and not s["flying"]:
            break
        time.sleep(0.1)
    if not s:
        return check(name, False, "gone")
    bad = []
    if s["moving"]:
        bad.append("never came to rest")
    shown = sorted((p for p in s["pills"] if p["shown"]), key=lambda p: p["start"])
    for p in shown:
        if abs(p["a"] - p["start"]) > 1 or abs(p["b"] - p["start"] - p["length"]) > 1:
            bad.append(f"pill not where it belongs {p}")
    # Start and end pills may only collide when the screen is really too small
    for a, b in zip(shown, shown[1:]):
        if a["start"] + a["length"] > b["start"] + 0.5:
            bad.append(f"overlap {a['side']} {b['side']} {a['start'] + a['length'] - b['start']:.0f}px")
    if s["aimed"] and not s["aimed"].get("gone"):
        if None in (s["bl"], s["br"]):
            bad.append("blob is not a number")
        elif abs(s["bl"] - s["aimed"]["a"]) > 1 or abs(s["br"] - s["aimed"]["b"]) > 1:
            bad.append(f"blob missed {s['bl']:.0f}-{s['br']:.0f} {s['aimed']}")
        elif not any(p["start"] - 1 <= s["bl"] and s["br"] <= p["start"] + p["length"] + 1 for p in shown):
            bad.append("blob outside every pill")
    check(name, not bad, "; ".join(bad))
    return s


def schema():
    text = open(f"{HERE}/core/schema.js").read()
    out = []
    for kind, key, rest in re.findall(r'^\s*(int|real|bool|color|choice|text)\("(\w+)",(.*)$', text, re.M):
        out.append((kind, key, rest))
    return out


def rss(p):
    return int(re.search(r"VmRSS:\s+(\d+)", open(f"/proc/{p.pid}/status").read())[1]) / 1024


shell = start()
try:
    settled("comes to rest after starting")

    n = len(json.loads(call("probe", "places")))
    check("has targets", n > 5, n)
    if part in ("", "looks"):
        for i in list(range(n)) + [n - 1, 0, n - 1, 0]:
            call("probe", "hover", i)
            time.sleep(0.45)
        settled("blob after visiting everything")
        for _ in range(60):
            call("probe", "hover", rnd.randrange(-1, n))
            if rnd.random() < 0.3:
                call("probe", "press", rnd.choice(["true", "false"]))
        call("probe", "press", "false")
        call("probe", "hover", -1)
        time.sleep(0.6)
        settled("blob after 60 frantic hovers")

        for edge in ("top", "left", "right", "bottom", "left", "top"):
            put("edge", edge)
            time.sleep(0.5)
            s = settled(f"edge {edge}")
            check(f"edge {edge} has the right shape", (s["h"] > s["w"]) == (edge in ("left", "right")), (s["w"], s["h"]))
        for edge in rnd.choices(("top", "left", "right", "bottom"), k=25):
            put("edge", edge)
        put("edge", "top")
        time.sleep(0.5)
        settled("25 fast edge changes")

        for kind, key, rest in schema():
            if key in ("edge", "monitorApp", "weatherPlace", "animations", "font"):
                continue
            if kind in ("int", "real"):
                nums = re.findall(r"-?\d+\.?\d*", re.sub(r'"[^"]*"', "", rest))
                lo, hi = float(nums[1]), float(nums[2])
                values = [lo, hi, 1e9, -1e9]
            elif kind == "bool":
                values = [True, False]
            elif kind == "color":
                values = ["#000000", "#80ff0000", "nope"]
            elif kind == "choice":
                values = json.loads(re.search(r"\[.*?\]", rest)[0])
            else:
                values = ["", "x,,;,☃", "a" * 3000]
            for v in values:
                put(key, v)
            time.sleep(0.05)
            call("slosh", "undo")
            put(key, json.loads(call("slosh", "get", key)))
            if shell.poll() is not None:
                check(f"survives {key}", False, "crashed")
                break
            call("probe", "raw", '{"values":{"edge":"top"}}')
        time.sleep(0.6)
        settled("every setting to its extremes")

    put("edge", "top")
    time.sleep(0.6)
    if part in ("", "data"):
        for junk in ("", "{", "[]", "null", "5", '{"values":5}', '{"values":null}', '{"values":{"layout":{"start":"x"}}}',
                     '{"values":{"layout":{"start":[[1,null,"nope","custom:gone"]],"center":7,"end":[]}}}',
                     '{"values":{"layout":null,"actions":[],"custom":{"a":1},"bounce":"NaN","accent":"#12"}}'):
            with open(f"{cfg}/config.json", "w") as f:
                f.write(junk)
            time.sleep(0.35)
            check(f"survives file {junk[:44]!r}", shell.poll() is None)
            if junk in ("", "{", "[]", "null", "5"):
                check(f"reports file {junk!r}", state()["problem"] != "")
                check(f"leaves file {junk!r} alone", open(f"{cfg}/config.json").read() == junk)
        with open(f"{cfg}/config.json", "w") as f:
            f.write('{"values":{"edge":"top"}}')
        time.sleep(0.6)
        settled("recovers from junk files")
        check("import refuses commands", call("probe", "raw", '{"values":{"edge":"top","custom":[{"name":"x","command":"touch %s/pwned"}],"monitorApp":"x"}}' % cfg) == "true"
              and call("slosh", "get", "custom") == "[]")

        names = ["start", "search", "tasks", "desktops", "title", "media", "visualizer", "stats", "weather", "tray", "player", "quick", "volume",
                 "battery", "clock", "settings"]
        for i in range(20):
            l = {s: [rnd.choices(names, k=rnd.randrange(0, 4)) for _ in range(rnd.randrange(0, 3))] for s in ("start", "center", "end")}
            put("layout", l)
        put("layout", {"start": [], "center": [], "end": []})
        time.sleep(0.4)
        settled("an empty bar")
        call("probe", "raw", '{"values":{"edge":"top"}}')
        time.sleep(0.6)
        s = settled("20 random layouts, then the default")
        check("no targets left behind", s["targets"] <= n + 3, (s["targets"], n))

        put("custom", [{"name": 'we"ird $(x) ☃', "command": "yes | head -c 9000000", "every": 1}, {"name": "slow", "command": "sleep 30", "every": 1},
                       {"name": "bad", "command": "exit 3", "every": 1}, {"name": "gone", "command": "/no/such", "every": 1}])
        put("layout", {"start": [["start"]], "center": [], "end": [['custom:we"ird $(x) ☃', "custom:slow", "custom:bad", "custom:gone"]]})
        time.sleep(4)
        settled("awful custom commands")
        call("probe", "raw", '{"values":{"edge":"top"}}')

        for i in range(12):
            call("slosh", rnd.choice(["launcher", "telemetry", "settings", "close"]))
        for p in ("look", "motion", "layout", "bar", "apps", "media", "lab", "stats", "tasks", "clock", "system", "quick", "switcher", "keys", "clips", "actions", "custom", "profiles", "nope"):
            call("slosh", "page", p)
        call("slosh", "close")
        time.sleep(0.8)
        check("panels close again", state()["sheet"] == "")

        for name in ("one", "../../evil", "ü spaced", "one"):
            call("probe", "profile", "save", name)
            time.sleep(0.15)
        time.sleep(0.6)
        files = sorted(os.listdir(f"{cfg}/profiles"))
        check("profiles stay in their folder", "one.json" in files and not os.path.exists(f"{cfg}/../evil.json"), files)
        put("bounce", 77)
        call("slosh", "profile", "one")
        time.sleep(0.5)
        check("profile loads", call("slosh", "get", "bounce") == "45", call("slosh", "get", "bounce"))

    if part in ("", "windows"):
        before = rss(shell)
        apps = []
        for i in range(12):
            apps.append(subprocess.Popen(["qml6", f"{HERE}/tests/window.qml"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
            time.sleep(0.08)
        time.sleep(1.5)
        settled("12 windows opened")
        for a in apps:
            a.kill()
            a.wait()
        time.sleep(1)
        settled("12 windows killed")

        w = subprocess.Popen(["qml6", f"{HERE}/tests/window.qml"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        time.sleep(1.5)
        look = lambda: json.loads(call("probe", "look", call("probe", "find", "slosh stress")))
        click = lambda g: (call("probe", "gesture", call("probe", "find", "slosh stress"), g), time.sleep(0.7))
        if int(call("probe", "find", "slosh stress")) < 0:
            check("own window is on the bar", False)
        else:
            if not look()["focused"]:
                click("left")
            check("click focuses a window", look()["focused"], look())
            settled("blob on the focused window")
            click("left")
            check("second click minimizes", look()["small"], look())
            click("left")
            check("third click restores", look()["focused"] and not look()["small"], look())
            click("right")
            check("right click opens a menu", "Close" in look()["menu"] and state()["sheet"] == "menu", look())
            call("probe", "pick", "Close")
            time.sleep(1)
            check("menu closes the window", w.poll() is not None)
        w.kill()
        w.wait()

        put("hide", "auto-hide")
        put("hideDelay", 0)
        time.sleep(0.8)
        check("auto-hide hides", state()["hidden"])
        call("slosh", "telemetry")
        time.sleep(0.5)
        check("auto-hide returns for panels", not state()["hidden"])
        call("slosh", "close")
        put("hide", "always")
        time.sleep(0.6)
        settled("auto-hide off again")

        subprocess.run(["pkill", "-9", "-P", str(shell.pid), "-f", "stats.py"])
        time.sleep(2.5)
        check("telemetry comes back after a crash", subprocess.run(["pgrep", "-P", str(shell.pid), "-f", "stats.py"], capture_output=True).returncode == 0)

        for i in range(300):
            put("bounce", rnd.randrange(0, 91))
            if i % 10 == 0:
                put("thickness", rnd.randrange(28, 97))
        put("thickness", 48)
        time.sleep(1)
        settled("300 fast changes")
        check("memory stays put", rss(shell) - before < 150, f"{before:.0f} to {rss(shell):.0f} MB")

        call("slosh", "close")
        t0 = sum(map(int, open(f"/proc/{shell.pid}/stat").read().rsplit(")", 1)[1].split()[11:13]))
        time.sleep(5)
        t1 = sum(map(int, open(f"/proc/{shell.pid}/stat").read().rsplit(")", 1)[1].split()[11:13]))
        print(f"     idle CPU {(t1 - t0) / 5:.1f}% of one core, {rss(shell):.0f} MB")
        check("quiet when idle", (t1 - t0) / 5 < 8, (t1 - t0) / 5)
        check("still alive", shell.poll() is None)
        if subprocess.run(["busctl", "--user", "status", "org.freedesktop.Notifications"], capture_output=True, text=True, env=env).stdout.count(f"PID={shell.pid}\n"):
            send = lambda *a: subprocess.Popen(["notify-send", *a], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            shown = lambda: json.loads(call("probe", "notices"))
            for i in range(40):
                send(f"n{i}", "<b>x</b>&amp;" * rnd.randrange(400), "-i", "no-such-icon")
            time.sleep(1.5)
            check("40 notifications at once", len(shown()) == 4, shown())
            put("noticeTime", 2)
            time.sleep(3.2)
            check("they leave again", shown() == [], shown())
            put("noticeQuiet", True)
            send("quiet")
            send("urgent", "-u", "critical")
            time.sleep(0.6)
            check("do not disturb lets urgent ones through", shown() == ["urgent"], shown())
            put("notices", False)
            time.sleep(0.4)
    helper = subprocess.run(["pgrep", "-P", str(shell.pid), "-f", "stats.py"], capture_output=True, text=True).stdout.split()
finally:
    shell.send_signal(signal.SIGTERM)
    shell.wait()

time.sleep(1)
check("no helper left running", helper and not any(os.path.exists(f"/proc/{p}") for p in helper), helper)
log = re.sub(r"\x1b\[[0-9;]*m", "", open(f"{cfg}/log.txt").read())
seen = {}
for line in log.splitlines():
    if re.search(r"WARN|ERROR", line) and not re.search(r"built against|host portal|org.bluez|could not be read|connect pipewire context", line):
        seen[line.strip()] = seen.get(line.strip(), 0) + 1
check("no warnings", not seen)
for line, count in sorted(seen.items(), key=lambda x: -x[1])[:25]:
    print(f"     {count}x {line[:260]}")
print(f"\nseed {seed}: {len(failures)} failures")
shutil.rmtree(cfg)
sys.exit(bool(failures))
