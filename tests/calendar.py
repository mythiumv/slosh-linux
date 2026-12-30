"""The calendar and the notifications behind it. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/calendar.py days"    or notes, open
"""
import datetime, os, re, sys
if sys.argv[1:] == ["open"]:     # Two apps of our own
    R = os.environ["XDG_RUNTIME_DIR"]; A = os.environ["XDG_DATA_HOME"] + "/applications"
    if "slosh-nested" not in R: raise SystemExit("Run this through nested.sh.")
    if os.path.islink(A): os.unlink(A)
    os.makedirs(A)
    for name in ("chatapp", "shutapp"): open(f"{A}/{name}.desktop", "w").write(f"[Desktop Entry]\nType=Application\nName={name.title()}\nExec=touch {R}/{name}\n")
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def look(): return json.loads(call("probe", "part", "calendar"))
def until(test, most=5):
    end = time.time() + most
    while time.time() < end:
        v = test()
        if v: return v
        time.sleep(.05)
def click(p, button=272, wait=500): mouse(f"m {p[0]} {p[1]} w 120 d {button} w 50 u {button} w {wait}")
def send(*a): return subprocess.Popen(["notify-send", *a], env=env, stdout=subprocess.PIPE, text=True)
def popups(): return json.loads(call("probe", "notices"))
def titles(): return [n["title"] for n in look()["list"]]
LEFT, RIGHT, HOME, ESC = 105, 106, 102, 1
part = sys.argv[1] if len(sys.argv) > 1 else ""
clock = [json.loads(call("probe", "where", str(datetime.date.today().year))), Y]
today = datetime.date.today()
if part in ("", "days"):
    click(clock, wait=1500); l = look(); s = st(); ok("a click on the clock opens it", s["sheet"] == "calendar" and l["open"], s["sheet"])
    ok("above the clock, on the screen", l["card"][0] < clock[0] < l["card"][0] + l["card"][2] and l["card"][0] + l["card"][2] <= 1920 and l["card"][1] + l["card"][3] < Y, l["card"])
    ok("the notifications sit on top of it", l["pile"] and abs(l["pile"][1] + l["pile"][3] + 10 - l["card"][1]) < 2 and l["blur"] < .01, (l["pile"], l["card"])); shot("k-open")
    def cell(i, l): return [l["view"][0] + (i % 7 + .5) * l["view"][2], l["view"][1] + (i // 7 + .5) * l["view"][3]]
    first = datetime.date.fromisoformat(l["days"][0]); ok("today is where it should be", first + datetime.timedelta(l["home"]) == today, (l["days"], l["home"]))
    ok("the blob rests on it", abs(l["blob"][0] + l["blob"][2] / 2 - (l["home"] % 7 + .5) * l["view"][2]) < 1 and abs(l["blob"][1] - l["home"] // 7 * l["view"][3]) < 1, l["blob"])
    i = 17 if l["home"] != 17 else 18; x, y = cell(i, l); mouse(f"m {x} {y} w 900"); l = look(); day = first + datetime.timedelta(i); n = (day - today).days
    ok("pointing at a day moves it there", abs(l["blob"][0] + l["blob"][2] / 2 - (i % 7 + .5) * l["view"][2]) < 1 and str(day.day) in l["told"], l); shot("k-day")
    mouse("s 15 w 900"); l = look(); ok("the wheel changes the month", l["month"] == 1 and abs(l["at"] - 1) < .01, l)
    mouse(f"m 600 300 w 100 k {LEFT} w 150 k {LEFT} w 900"); l = look(); ok("arrows too", l["month"] == -1, l["month"]); mouse(f"k {HOME} w 300"); until(lambda: not look()["moving"]); l = look(); ok("Home comes back", l["month"] == 0 and not l["moving"], l)
    x, y = cell(24, l); mouse(f"m {x} {y} w 100 d 272 w 40 " + " ".join(f"m {x - 22 * k} {y} w 25" for k in range(1, 9)) + " w 150"); d = look(); ok("dragging pulls the month along", d["dragging"] and abs(d["at"] - 176 / (7 * d["view"][2])) < .05, d); shot("k-drag"); mouse("u 272 w 900"); l = look(); ok("and turns the page", l["month"] == 1 and abs(l["at"] - 1) < .01, l)
    # Every month of some years, whatever the locale's first day
    bad = []
    mouse(f"m 600 300 w 100 k {HOME} w 500")
    for m in range(1, 15):
        mouse(f"k {RIGHT} w 60"); l = look(); a, b = map(datetime.date.fromisoformat, l["days"]); f = datetime.date(today.year + (today.month - 1 + m) // 12, (today.month - 1 + m) % 12 + 1, 1)
        if (b - a).days != 41 or not 0 <= (f - a).days < 7 or a.weekday() != first.weekday(): bad.append((m, l["days"]))
    ok("the coming months are right", not bad, bad[:3])
    mouse(f"k {ESC} w 700"); ok("Esc closes it", st()["sheet"] == "" and not look()["pile"])
    mouse("k 0 w 1 h 125 w 40 k 49 w 40 r 125 w 1400"); l = look(); ok("Super+N opens it at the clock", st()["sheet"] == "calendar" and l["card"][0] < clock[0] < l["card"][0] + l["card"][2], (st()["sheet"], l["card"])); call("slosh", "close"); time.sleep(.6)
    # First the calendar, then the rest from behind it
    call("slosh", "calendar"); seen = []; end = time.time() + 1.6
    while time.time() < end: seen.append(look())
    early = [f for f in seen if f["rise"] < .02]; mid = [f for f in seen if .1 < f["rise"] < .9]
    ok("the calendar comes first", early and mid and early[-1]["card"][1] < early[0]["card"][1] + 1, len(early)); ok("the notifications start blurred, behind it", all(f["blur"] > .05 and f["pile"][1] + f["pile"][3] > f["card"][1] - 12 for f in mid), mid[:2]); ok("and end sharp, on top", seen[-1]["blur"] < .01 and abs(seen[-1]["pile"][1] + seen[-1]["pile"][3] + 10 - seen[-1]["card"][1]) < 2, seen[-1])
    call("slosh", "close"); time.sleep(.6); call("slosh", "set", "animations", "false"); call("slosh", "calendar"); time.sleep(.3); l = look(); ok("works without animations", l["rise"] == 1 and l["blur"] == 0 and not l["moving"], l); call("slosh", "close"); call("slosh", "set", "animations", "true")
    for edge in ("top", "left", "right"):
        call("slosh", "set", "edge", json.dumps(edge)); time.sleep(1.5); call("slosh", "calendar"); time.sleep(1.4); l = look(); c, p = l["card"], l["pile"]
        ok(f"{edge}: both fit and do not overlap", p and min(c[0], c[1], p[0], p[1]) >= 0 and max(c[1] + c[3], p[1] + p[3]) <= 1080 and (p[1] >= c[1] + c[3] or p[1] + p[3] <= c[1]), (c, p)); call("slosh", "close"); time.sleep(.5)
if part == "open":
    call("slosh", "set", "noticeTime", 30)
    def window(name): return subprocess.Popen(["kitty", "--config", "NONE", "--class", name, "--title", name, "sh", "-c", "sleep 200"], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    def front(name): return json.loads(call("probe", "task", name) or "null")
    def active(name): t = front(name); return bool(t and t["active"])
    chat = window("chatapp"); until(lambda: active("chatapp"), 10); other = window("other"); ok("another window is in front", until(lambda: active("other"), 10) and not active("chatapp"), (front("chatapp"), front("other")))
    def back(): mouse(f"m {front('other')['at']} {Y} w 100 d 272 w 50 u 272 w 500"); return until(lambda: active("other"))
    pop = [1730, 1080 - 44 - 60]
    send("-a", "Chatapp", "Hi", "No action"); until(lambda: popups()); shot("n-popup"); click(pop); ok("a click on a notification brings its app to the front", until(lambda: active("chatapp")) and until(lambda: popups() == []) is True, (front("chatapp"), popups()))
    ok("back to the other", back()); w = send("-a", "Chatapp", "-A", "default=Open", "Hi", "It has one"); until(lambda: popups()); click(pop); ok("also when the app is told but does not come by itself", until(lambda: active("chatapp")) and w.wait(3) == 0 and w.stdout.read().strip() == "default", front("chatapp"))
    ok("back again", back()); send("-a", "Whatever", "-h", f"int:sender-pid:{chat.pid}", "Hi", "By process"); until(lambda: popups()); click(pop); ok("its process is enough", until(lambda: active("chatapp")), front("chatapp"))
    back(); send("-a", "Chatapp", "Hi", "x"); until(lambda: popups()); click(pop, 273); ok("a right click only closes it", popups() == [] and active("other"), popups())
    send("-a", "Shutapp", "Hi", "Not open"); until(lambda: popups()); click(pop); ok("an app without a window is started", until(lambda: os.path.exists(R + "/shutapp"))); ok("  the other one never was", not os.path.exists(R + "/chatapp"))
    send("-a", "Nobody", "Hi", "x"); until(lambda: popups()); click(pop); ok("without an app it just closes", popups() == [] and active("other"), popups()); back()
    send("-a", "Chatapp", "Listed", "One line"); send("-a", "Nobody", "Long", "word " * 60); time.sleep(.6); click(clock, wait=1500); shot("n-list"); click(look()["notes"]["Long"]); ok("in the list, one without an app unfolds", st()["sheet"] == "calendar" and "Long" in titles())
    click(look()["notes"]["Listed"]); ok("and one with an app takes you there", until(lambda: active("chatapp")) and st()["sheet"] == "" and "Listed" not in titles(), (front("chatapp"), st()["sheet"], titles())); chat.kill(); other.kill()
if part in ("", "notes"):
    call("slosh", "set", "noticeTime", 2); call("slosh", "set", "noticeMax", 8); mouse("m 900 400 w 100")
    ok("nothing new at first", not look()["unread"] and titles() == [])
    send("-a", "Chat", "One", "Hello <b>you</b>"); waiting = send("-a", "Chat", "-A", "default=Open", "-A", "yes=Yes", "Two", "Pick"); send("-a", "Mail", "Three", "A letter"); send("-a", "Mail", "-e", "Passing", "Not kept"); send("-a", "Files", "-t", "2100", "Timed", "Closes itself")
    time.sleep(.8); ok("they still pop up", sorted(popups()) == ["One", "Passing", "Three", "Timed", "Two"], popups()); shot("k-popups")
    ok("popups go", until(lambda: popups() == [])); l = look(); ok("and stay in the list, but not passing ones", sorted(titles()) == ["One", "Three", "Timed", "Two"], titles()); ok("the clock says so", l["unread"]); shot("k-dot")
    live = {n["title"]: (n["live"], n["buttons"]) for n in l["list"]}; ok("buttons keep working, unless the app set a time", live["Two"] == (True, 2) and not live["Timed"][0] and waiting.poll() is None, live)
    click(clock, wait=1500); l = look(); ok("looking makes them seen", not l["unread"]); ok("grouped by app", len(l["groups"]) == 3 and "more Chat" in l["notes"] and len(l["notes"]) == 4, (l["groups"], l["notes"])); shot("k-list")
    click(l["notes"]["more Chat"], wait=700); l = look(); ok("a group unfolds", {"One", "Two"} <= set(l["notes"]), l["notes"]); shot("k-unfolded")
    send("-a", "Chat", "Four", "While open"); time.sleep(.8); ok("one that comes now goes right in", "Four" in titles() and popups() == [] and not look()["unread"], (titles(), popups()))
    p = look()["notes"]["Three"]; mouse(f"m {p[0]} {p[1]} w 100 d 272 w 40 " + " ".join(f"m {p[0] + 15 * k} {p[1]} w 20" for k in range(1, 4)) + " u 272 w 600"); ok("a small swipe comes back", "Three" in titles())
    p = look()["notes"]["Three"]; mouse(f"m {p[0]} {p[1]} w 100 d 272 w 40 " + " ".join(f"m {p[0] + 20 * k} {p[1]} w 20" for k in range(1, 9)) + " u 272 w 600"); ok("a longer one removes it", "Three" not in titles() and "Timed" in titles(), titles())
    click(look()["notes"]["Two"], wait=600); ok("a click opens it in its app", waiting.poll() is not None and waiting.stdout.read().strip() == "default" and st()["sheet"] == "" and "Two" not in titles(), (waiting.poll(), titles()))
    # Updates and apps that take theirs back
    nid = subprocess.run(["notify-send", "-p", "-a", "Copy", "Copying", "10%"], env=env, capture_output=True, text=True).stdout.strip(); time.sleep(2.6); send("-r", nid, "-a", "Copy", "Copied", "Done"); time.sleep(.5); ok("an update replaces it", "Copied" in titles() and "Copying" not in titles() and len([t for t in titles() if t.startswith("Cop")]) == 1, titles())
    subprocess.run(["busctl", "--user", "call", "org.freedesktop.Notifications", "/org/freedesktop/Notifications", "org.freedesktop.Notifications", "CloseNotification", "u", nid], env=env); time.sleep(.4); ok("one its app takes back is gone", "Copied" not in titles(), titles())
    call("slosh", "calendar"); time.sleep(1.3); click(look()["quiet"], wait=400); ok("the bell turns on do not disturb", json.loads(call("slosh", "get", "noticeQuiet"))); call("slosh", "close"); time.sleep(.5)
    send("-a", "Chat", "Quietly"); time.sleep(.5); ok("then they only land in the list", popups() == [] and "Quietly" in titles() and look()["unread"]); call("slosh", "set", "noticeQuiet", "false")
    for i in range(120): send("-a", f"App {i % 9}", f"n{i}", "text " * 40)
    until(lambda: len(titles()) == 100, 8); time.sleep(1); ok("at most 100 are kept", len(titles()) == 100, len(titles())); call("slosh", "calendar"); time.sleep(1.5); l = look(); ok("many still fit the screen", l["pile"][1] >= 0, l["pile"]); shot("k-many")
    click(l["clear"], wait=800); l = look(); ok("Clear clears", l["list"] == [] and l["groups"] == [] and not l["unread"]); shot("k-empty"); call("slosh", "close")
    send("last"); time.sleep(.5); call("slosh", "set", "notices", "false"); time.sleep(.5); ok("turned off, nothing is kept", titles() == [] and not look()["unread"]); call("slosh", "calendar"); time.sleep(1); ok("and the calendar is alone", look()["open"] and not look()["pile"])
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if re.search("TypeError|ReferenceError|Unable to assign|[Bb]inding loop|CalendarPanel|Notices", l)}); ok("no complaints", not bad, bad[:6])
q.terminate(); rat.kill()
sys.exit(failures > 0)
