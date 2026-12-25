"""Ends the app a window belongs to: endtask.py [only] <pid>... [not <pid>...]

Takes the process, what it started and its helpers, never what merely shares a
terminal or launcher with it. The pids after "not" have windows of their own, like an editor
opened from a terminal, and stay with all they started. Asks first (TERM), then insists (KILL).
"only" ends just those processes. A pid may be written pid@start (from /proc/<pid>/stat),
and is then left alone if its number has gone to another process since."""
import json, os, signal, sys, time

NEVER = {"systemd", "init", "kwin_wayland", "kwin_wayland_wr", "Xwayland", "plasmashell", "dbus-daemon", "dbus-broker", "dbus-broker-lau",
         "qs", "quickshell", "plasma_session", "startplasma-way", "kded6", "ksmserver", "pipewire", "wireplumber", "pipewire-pulse", "sddm", "login"}

def read(pid):
    try:
        with open(f"/proc/{pid}/stat") as f: name, rest = f.read().split("(", 1)[1].rsplit(")", 1)
        rest = rest.split()
        with open(f"/proc/{pid}/cgroup") as f: group = f.read().strip().split("::", 1)[-1]
        return {"pid": pid, "name": name, "parent": int(rest[1]), "born": int(rest[19]), "group": group, "uid": os.stat(f"/proc/{pid}").st_uid}
    except (OSError, ValueError, IndexError): return None

def snapshot(): return {p["pid"]: p for p in (read(int(d)) for d in os.listdir("/proc") if d.isdigit()) if p}

def family(all, pid, spare=()):
    """The processes of the app that pid is part of, or none when it must not be ended"""
    p = all.get(pid)
    if not p or p["uid"] != os.getuid() or p["name"] in NEVER or pid == os.getpid(): return []
    # Never upwards: a parent may be a terminal, a script or another app
    root = p
    children = {}
    for q in all.values(): children.setdefault(q["parent"], []).append(q)
    spared, todo = set(), [q for q in spare if q != pid]
    while todo:
        q = todo.pop()
        if q in spared or q == pid: continue
        spared.add(q)
        todo += [c["pid"] for c in children.get(q, [])]
    found, todo = {}, [root]
    while todo:
        q = todo.pop()
        # An app this one opened has a unit of its own, and is not part of it
        if q["pid"] in found or q["pid"] in spared or q["group"] != root["group"] or q["name"] in NEVER: continue
        found[q["pid"]] = q
        todo += children.get(q["pid"], [])
    # Helpers that let go of their parent, when the whole unit is this app's
    unit = root["group"].rsplit("/", 1)[-1]
    if unit.startswith("app-") and not unit.startswith("app-slosh@"):
        mates = [q for q in all.values() if q["group"] == root["group"]]
        first = min(mates, key=lambda q: (q["born"], q["pid"]))
        if first["pid"] in found:
            for q in mates:
                if q["name"] not in NEVER and q["pid"] not in spared: found[q["pid"]] = q
    found.pop(os.getpid(), None)
    return list(found.values())

def protected(p):
    """Never ended: other users' processes, the desktop, and Slosh with its helpers"""
    return p["uid"] != os.getuid() or p["name"] in NEVER or p["group"].rsplit("/", 1)[-1].startswith("app-slosh@")

def end(pids, spare=(), patience=2.0, only=False, born={}):
    all, targets = snapshot(), {}
    for pid in pids:
        if pid in born and (pid not in all or all[pid]["born"] != born[pid]): continue
        if only: found = [all[pid]] if pid in all and pid != os.getpid() and not protected(all[pid]) else []
        else: found = family(all, pid, [s for s in spare if s not in pids])
        for p in found: targets[p["pid"]] = p
    held = []       # A pidfd keeps meaning the same process, even if its number is reused
    for pid, p in targets.items():
        try: fd = os.pidfd_open(pid)
        except OSError: continue
        now = read(pid)
        if now and now["born"] == p["born"]: held.append(fd)
        else: os.close(fd)
    def tell(sig):
        left = 0
        for fd in held:
            try: signal.pidfd_send_signal(fd, sig); left += 1
            except OSError: pass
        return left
    tell(signal.SIGTERM)
    until = time.monotonic() + patience
    while time.monotonic() < until and tell(0): time.sleep(0.05)
    tell(signal.SIGKILL)
    return sorted(targets)

if __name__ == "__main__":
    args = sys.argv[1:]
    only = args[:1] == ["only"]
    cut = args.index("not") if "not" in args else len(args)
    born = {}
    def number(list):
        out = []
        for a in list:
            pid, _, start = a.partition("@")
            if not pid.isdigit() or int(pid) <= 1 or start and not start.isdigit(): continue
            out.append(int(pid))
            if start: born[int(pid)] = int(start)
        return out
    print(json.dumps(end(number(args[only:cut]), number(args[cut:]), only=only, born=born)))
