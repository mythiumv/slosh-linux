"""Drags apps around the bar, with made-up apps. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/drag.py"
"""
import os, re, tempfile
T = tempfile.mkdtemp(prefix="slosh-drag-")
os.makedirs(T + "/share/applications")
for a in "abcd":
    open(f"{T}/share/applications/fake{a}.desktop", "w").write(f"[Desktop Entry]\nType=Application\nName=Fake {a}\nIcon=firefox\nExec=touch {T}/ran-{a}\n")
    os.mkdir(f"{T}/{a}"); open(f"{T}/{a}/shell.qml", "w").write(f"//@ pragma AppId fake{a}\nimport QtQuick\nimport Quickshell\nFloatingWindow {{ title: 'Fake {a}' }}\n")
os.environ.update(XDG_DATA_HOME=T + "/share", XDG_CACHE_HOME=T + "/cache")
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-m", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def apps(): return json.loads(call("probe", "apps"))
def order(): return "".join(a[0][4:] if a[0].startswith("fake") else "*" for a in apps())
def pins(): return json.loads(call("slosh", "get", "pinned")).replace("fake", "").replace(",", "")
def pin(s): call("slosh", "set", "pinned", json.dumps(",".join("fake" + c for c in s))); time.sleep(.7)
def where(c): return next(a[1] for a in apps() if a[0] == "fake" + c)
upright = False
def go(at): return f"m {LINE} {at}" if upright else f"m {at} {LINE}"
LINE = Y
def drag(c, to, end=True, steps=8):
    at = where(c)
    mouse(" ".join([go(at), "w 300 d 272 w 80"] + [f"{go(at + (to - at) * i / steps)} w 16" for i in range(1, steps + 1)] + ["w 250"] + (["u 272 w 900"] if end else [])))
def ran(): return [f for f in os.listdir(T) if f.startswith("ran")]
pin("abcd"); ok("pins come in order", order().replace("*", "") == "abcd", apps())
drag("a", where("c") + 4); ok("drag to the right", order().replace("*", "") == "bcad", order()); ok("the pins follow", pins() == "bcad", pins())
drag("d", where("b") - 4); ok("drag to the front", order().replace("*", "") == "dbca" and pins() == "dbca", (order(), pins()))
drag("d", where("a") + 4, steps=1); ok("one big jump", order().replace("*", "") == "bcad" and pins() == "bcad", (order(), pins()))
drag("b", where("b") + 9); ok("a small nudge changes nothing", pins() == "bcad", pins())
drag("b", 1900, end=False); s = st(); a = [x for x in apps() if x[3]]
ok("the blob holds the app", a and s["aimed"]["a"] <= a[0][1] <= s["aimed"]["b"], (a, s["aimed"])); shot("g-far"); mouse("u 272 w 900")
ok("it stays inside the pill", order().replace("*", "") == "cadb", order())
ok("everything settles", all(abs(x[2]) < .1 and not x[3] for x in apps()), apps())
ok("no drag starts an app", not ran(), ran())
at = where("c"); mouse(f"m {at} {Y} w 300 d 272 w 60 u 272 w 700"); ok("a click still does", ran() == ["ran-c"], ran())
wins = [subprocess.Popen(["qs", "-p", f"{T}/{c}"], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for c in "db"]; time.sleep(2.5)
ok("open pins keep their place", order().replace("*", "") == "cadb", apps())
pin("bdca"); ok("changing pins moves open apps too", order().replace("*", "") == "bdca", order())
pin("ca"); o = order(); pin("dcba"); ok("unpin and pin again", order().replace("*", "") == "dcba", (o, order()))
drag("d", where("a") + 4); ok("drag an open app", order().replace("*", "") == "cbad" and pins() == "cbad", (order(), pins()))
x = where("c"); mouse(f"{go(x)} w 300 d 272 w 60 {go(x + 30)} w 100"); wins[0].kill(); time.sleep(.8); mouse(f"{go(x + 200)} w 200 u 272 w 900")
ok("an app closing meanwhile", sorted(pins()) == list("abcd") and all(not a[3] for a in apps()) and q.poll() is None, (pins(), apps()))
pin("abcd"); x = where("a"); mouse(f"{go(x)} w 300 d 272 w 60 {go(x + 30)} w 100"); pin("bc"); mouse(f"{go(x + 60)} w 200 u 272 w 900")
ok("unpinning what is dragged", sorted(pins()) == ["b", "c"] and st()["aimed"] is not None, (pins(), apps()))
pin("abcd"); call("slosh", "set", "edge", '"left"'); time.sleep(1.5); upright = True; LINE = 30
drag("a", where("c") + 4); ok("works on a side bar", order().replace("*", "") == "bcad", order())
before = pins(); mouse(" ".join(f"{go(where(c))} w 30 d 272 {go(300 + i * 90)} u 272" for i, c in enumerate("abcdabcd")) + " w 1200"); ok("frantic dragging", sorted(pins()) == list("abcd") and pins() == order().replace("*", ""), (pins(), order()))
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|Could not load icon|systemd version", l, re.I)})
ok("no warnings", not bad, bad[:8])
for p in wins: p.kill()
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
