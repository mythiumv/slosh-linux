"""Runs Audio Lab's filter for what you hear: filter.py CONF

Each line on stdin is [nick, config]. A new filter takes the apps over before the old
one ends, as WirePlumber pauses the player when the output it plays to goes away. The
last one hands them back to the device, when stdin ends or on SIGTERM."""
import array, json, math, os, random, select, signal, subprocess, sys, time, wave

def objects(kind):
    # Something that changes meanwhile can make it unreadable, which must not look like nothing is linked
    for _ in range(5):
        try: return [o for o in json.loads(subprocess.run(["pw-dump"], capture_output=True, text=True, timeout=2).stdout) if o.get("type", "").endswith(":" + kind) and o.get("info")]
        except (subprocess.TimeoutExpired, ValueError): pass
    return []       # No PipeWire
def find(nick, name): return next((o["id"] for o in objects("Node") if (o["info"].get("props") or {}).get("node.nick") == nick and o["info"]["props"].get("node.name") == name), None)
def linked(end, node): return any(o["info"][end + "-node-id"] == node for o in objects("Link"))
def until(seconds, done):
    end = time.monotonic() + seconds
    while not done() and time.monotonic() < end: time.sleep(0.02)

def halls(where, seconds=(0.2, 0.6, 1.5, 4)):
    """Rooms for the reverb, `halls` in core/lab.js: noise that fades away, other noise on each side"""
    for i, long in enumerate(seconds):
        path = f"{where}{i}.wav"
        if os.path.exists(path): continue
        dice, n = random.Random(i), round(48000 * long)
        noise = array.array("h", [round(32767 * dice.uniform(-1, 1) * math.exp(-4 * (k // 2) / n)) for k in range(2 * n)])
        with wave.open(path + ".new", "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000); w.writeframes(noise.tobytes())
        os.rename(path + ".new", path)

running = []        # (nick, process), the newest last
def start(nick, conf):
    with os.fdopen(os.open(sys.argv[1], os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f: f.write(conf)
    p = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "pipewire", "-c", sys.argv[1]], stdin=subprocess.DEVNULL)
    running.append((nick, p))
    def ready():
        node = find(nick, "slosh_eq_out")
        return p.poll() is not None or node is not None and linked("output", node)
    until(3, ready)
def retire(nick, p):
    node = find(nick, "slosh_eq") if p.poll() is None else None
    if node is not None:
        # WirePlumber then links the apps past it. The entry goes away with the node.
        subprocess.run(["pw-metadata", "-n", "filters", str(node), "filter.smart.disabled", "true", "Spa:String:JSON"], capture_output=True)
        until(2, lambda: not linked("input", node))
    p.terminate()
    try: p.wait(2)
    except subprocess.TimeoutExpired: p.kill()

def serve():
    text = b""
    while True:
        dead = [os.pidfd_open(running[-1][1].pid)] if running else []
        try: ready = select.select([0] + dead, [], [])[0]
        finally: [os.close(fd) for fd in dead]
        if 0 not in ready: return 1
        more = os.read(0, 65536)
        if not more: return 0
        text += more
        *lines, text = text.split(b"\n")
        if not lines: continue
        start(*json.loads(lines[-1]))       # Only the latest counts
        if running[-1][1].poll() is not None: return 1
        while len(running) > 1: retire(*running[0]); del running[0]

if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    try:
        halls(os.path.dirname(sys.argv[1]) + "/slosh-hall")
        code = serve()
    finally:
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        for one in running: retire(*one)
    sys.exit(code)
