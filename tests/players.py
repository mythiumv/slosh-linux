"""The play button with several players. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/players.py"
"""
import os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
def media(): return json.loads(call("probe", "media"))
def button(n): return next(x for k, x in json.loads(call("probe", "buttons")) if k == n)
def press(n="play or pause", wait=400): mouse(f"m {button(n)} {Y} w 60 d 272 w 30 u 272 w {wait}")
def band(*specs):
    p = subprocess.Popen([sys.executable, D + "/tests/song.py", *specs], stdin=subprocess.PIPE, stdout=open(S + "/song.txt", "w"), text=True, bufsize=1); time.sleep(1.5); return p
def calls(): return open(S + "/song.txt").read().split("\n")[:-1]
def end(p): p.kill(); time.sleep(1)
p = band("alpha:Song A:Playing"); press(); a = media(); press(); b = media()
ok("one player: pause, then play", not a["playing"] and b["playing"], (a, b, calls())); end(p)
for order in (("alpha:Song A:Paused", "beta:Song B:Playing"), ("beta:Song B:Playing", "alpha:Song A:Paused")):
    p = band(*order); before = media(); press(); a = media(); press(); b = media()
    ok(f"two players {order[0][:5]} first: pausing keeps the song", before["name"] == a["name"] == b["name"] == "Beta" and not a["playing"] and b["playing"], (before, a, b, calls())); end(p)
p = band("alpha:Song A:Paused", "beta:Song B:Playing:300"); n0 = len(calls())
for _ in range(2): press(wait=60)
time.sleep(1); ok("a slow player: two quick presses end where they began", media()["playing"] and media()["name"] == "Beta", (media(), calls())); end(p)
p = band("alpha:Song A:Paused", "beta:Song B:Playing"); press(); p.stdin.write('alpha PlaybackStatus "Playing"\n'); time.sleep(.5)
ok("another player that starts takes over", media()["name"] == "Alpha", media()); press(); ok("and is the one that pauses", media()["name"] == "Alpha" and not media()["playing"] and calls()[-1] == "alpha Pause", (media(), calls())); end(p)
p = band("beta:Song B:Playing"); bad = []
for dx in range(-15, 16, 3):
    n = len(calls()); mouse(f"m {button('play or pause') + dx} {Y} w 60 d 272 w 30 u 272 w 150"); new = calls()[n:]
    if len(new) != 1 or new[0].split()[1] not in ("Play", "Pause"): bad.append((dx, new))
ok("the whole button works, edge to edge", not bad, bad)
n = len(calls()); mouse(f"m {button('play or pause')} {1079} w 60 d 272 w 30 u 272 w 200"); ok("and down to the screen edge", len(calls()) == n + 1, calls()[n:]); end(p)
p = band("alpha:Song A:Paused:80", "beta:Song B:Playing:80")
for n in (9, 10, 15, 20):
    was = media(); mouse(" ".join([f"m {button('play or pause')} {Y}"] + ["d 272 w 15 u 272 w 25"] * n)); time.sleep(1.8); now = media()
    ok(f"{n} quick presses", now["name"] == was["name"] and now["playing"] == (was["playing"] != bool(n % 2)), (was, now))
for i in range(6): press("next song", wait=40); press(wait=40); press(wait=40)
time.sleep(1.8); ok("skipping and pausing at once", media()["name"] == "Beta" and media()["playing"] and media()["title"] == "Song B 7", (media(), calls()[-20:])); end(p)
p = band("alpha:Song A:Paused", "beta:Song B:Playing"); press(); time.sleep(.5)
def title(t, wait): p.stdin.write(f'beta title "{t}"\n'); time.sleep(wait)
title("", .3); between = media(); title("Song C", .5); now = media(); ok("a moment without a title keeps the player", not between["playing"] and between["name"] == now["name"] == "Beta" and now["title"] == "Song C", (between, now))
title("", 1.8); ok("one that stays without gives way", media()["name"] == "Alpha", media()); end(p)
bad = [l.strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not any(x in l for x in ("built against", "portal", "pipewire", "org.bluez", "Could not load icon"))]
ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
