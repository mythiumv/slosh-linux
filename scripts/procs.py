"""Everything the task manager shows, as one JSON line per round: procs.py <interval ms>

What stays the same about a process (name, user, unit...) is only sent when it
is new or has changed; each round then has its numbers alone. Slosh runs this
only while the window can be seen."""
import ctypes, glob, importlib.util, json, os, pwd, socket, struct, sys, time

sys.dont_write_bytecode = True
here = os.path.dirname(os.path.abspath(__file__))
def borrow(name):
    spec = importlib.util.spec_from_file_location(name, f"{here}/{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module
stats, endtask = borrow("stats"), borrow("endtask")
read, number, TICKS, PAGE = stats.read, stats.number, stats.TICKS, stats.PAGE
ME, SELF = os.getuid(), os.getpid()

def raw(path):
    """Like read, but without the cost of a file object, as this happens a thousand times a round"""
    fd = os.open(path, os.O_RDONLY)
    try: return os.read(fd, 4096)
    finally: os.close(fd)

class Sample(ctypes.Structure):
    _fields_ = [("pid", ctypes.c_uint), ("at", ctypes.c_ulonglong), ("sm", ctypes.c_uint), ("mem", ctypes.c_uint), ("enc", ctypes.c_uint), ("dec", ctypes.c_uint)]

class Gpu:
    def __init__(self):
        self.card, self.seen, self.name, self.driver, self.each = stats.find_gpu(), 0, "", "", False
        self.nvidia = isinstance(self.card, stats.Nvidia)
        self.old = {}
        if self.nvidia:
            text = ctypes.create_string_buffer(96)
            if not self.card.lib.nvmlDeviceGetName(self.card.card, text, 96): self.name = text.value.decode(errors="replace")
            if not self.card.lib.nvmlSystemGetDriverVersion(text, 96): self.driver = text.value.decode(errors="replace")
        elif self.card: self.name = "AMD graphics"
    def coder(self, which):
        use, period = ctypes.c_uint(), ctypes.c_uint()
        return None if getattr(self.card.lib, which)(self.card.card, ctypes.byref(use), ctypes.byref(period)) else use.value
    def sample(self):
        if not self.card: return None
        out = dict(self.card.sample(), name=self.name, driver=self.driver)
        if self.nvidia: out.update(enc=self.coder("nvmlDeviceGetEncoderUtilization"), dec=self.coder("nvmlDeviceGetDecoderUtilization"))
        return out
    def processes(self, gone):
        """{pid: percent}, or None where the driver does not say"""
        if not self.card: return None
        return self.asked() if self.nvidia else self.counted(gone)
    def asked(self):
        count = ctypes.c_uint(0)
        ask = self.card.lib.nvmlDeviceGetProcessUtilization
        ask.argtypes = [ctypes.c_void_p, ctypes.POINTER(Sample), ctypes.POINTER(ctypes.c_uint), ctypes.c_ulonglong]
        code = ask(self.card.card, None, ctypes.byref(count), self.seen)
        if code not in (0, 6, 7): return None      # 6: nothing new, 7: this many
        if not count.value: return {}
        list = (Sample * count.value)()
        if ask(self.card.card, list, ctypes.byref(count), self.seen): return {}
        found = {}
        for s in list[:count.value]:
            if s.at > self.seen and s.sm <= 100: found.setdefault(s.pid, []).append(s.sm)
        self.seen = max([self.seen, *(s.at for s in list[:count.value])])
        return {p: sum(v) / len(v) for p, v in found.items()}
    def counted(self, gone):
        """AMD keeps busy time with each open file of the card"""
        now, out = {}, {}
        for pid in os.listdir("/proc"):
            if not pid.isdigit(): continue
            try:
                if os.stat(f"/proc/{pid}").st_uid != ME: continue
                for fd in os.listdir(f"/proc/{pid}/fd"):
                    if not os.readlink(f"/proc/{pid}/fd/{fd}").startswith("/dev/dri/"): continue
                    text = read(f"/proc/{pid}/fdinfo/{fd}")
                    lines = dict(l.split(":", 1) for l in text.splitlines() if ":" in l)
                    if "drm-client-id" in lines:
                        busy = sum(int(v.split()[0]) for k, v in lines.items() if k.startswith("drm-engine-"))
                        now[(int(pid), lines["drm-client-id"].strip())] = busy
            except (OSError, ValueError, IndexError): continue
        for key, busy in now.items():
            if key in self.old: out[key[0]] = min(out.get(key[0], 0) + max(busy - self.old[key], 0) / gone / 1e7, 100)
        self.old = now
        return out

users = {}
def user(uid):
    if uid not in users:
        try: users[uid] = pwd.getpwuid(uid).pw_name
        except KeyError: users[uid] = str(uid)
    return users[uid]

known = {}      # pid: what stays the same, and what counts up
def describe(pid, name, parent, born):
    base = f"/proc/{pid}/"
    uid = os.stat(base).st_uid
    try: group = raw(base + "cgroup").decode(errors="replace").strip().split("::", 1)[-1]
    except OSError: group = ""
    kernel = pid == 2 or parent == 2
    try: line = b"" if kernel else raw(base + "cmdline")
    except OSError: line = b""
    try: exe = "" if kernel or uid != ME else os.readlink(base + "exe").removesuffix(" (deleted)")
    except OSError: exe = ""
    words = [w for w in line.decode(errors="replace").split("\0") if w]
    # The kernel cuts names at 15 letters, the file it was started from has all of it
    full = name
    for path in [exe, *words[:1]]:
        last = path.rsplit("/", 1)[-1]
        if len(name) == 15 and last.startswith(name): full = last; break
    p = {"pid": pid, "parent": parent, "born": born, "name": full, "user": user(uid), "group": group, "exe": exe, "cmd": " ".join(words)[:300],
         "safe": 2 if uid != ME or kernel else 1 if endtask.protected({"uid": uid, "name": name, "group": group}) else 0}
    if kernel: p["kernel"] = True
    return p

def processes(gone, gpu):
    """The numbers of each process, and which ones are new or have changed"""
    out, new, threads = [], [], 0
    pids = [int(d) for d in os.listdir("/proc") if d.isdigit()]
    for pid in pids:
        if pid == SELF: continue
        try:
            text = raw(f"/proc/{pid}/stat").decode(errors="replace")
            name = text[text.find("(") + 1:text.rfind(")")]
            f = text[text.rfind(")") + 2:].split()
            parent, born, busy = int(f[1]), int(f[19]), int(f[11]) + int(f[12])
            k = known.get(pid)
            if not k or k["born"] != born: k = None
            # A program started through another, such as systemd-run, soon has a new name and unit
            if not k or k["raw"] != name or k["parent"] != parent or k["young"]:
                fresh = describe(pid, name, parent, born)
                if not k or any(k["said"].get(a) != b for a, b in fresh.items()): new.append(fresh)
                k = {"born": born, "raw": name, "parent": parent, "said": fresh, "young": (k["young"] - 1) if k else 3, "busy": k["busy"] if k else None, "io": k["io"] if k else None, "open": k["open"] if k else fresh["safe"] != 2, "kernel": fresh.get("kernel")}
                known[pid] = k
            private = 0
            if not k["kernel"]:
                m = raw(f"/proc/{pid}/statm").split()
                private = max(int(m[1]) - int(m[2]), 0) * PAGE
            disk = None
            if k["open"]:
                try:
                    io = raw(f"/proc/{pid}/io").split()
                    moved = int(io[9]) + int(io[11])
                    disk = max(moved - k["io"], 0) / gone if k["io"] is not None else 0
                    k["io"] = moved
                except PermissionError: k["open"] = False
            cpu = 100 * max(busy - k["busy"], 0) / TICKS / gone if k["busy"] is not None else 0
            k["busy"] = busy
            threads += int(f[17])
            out.append([pid, round(cpu, 1), private, None if disk is None else round(disk), None if gpu is None else round(gpu.get(pid, 0), 1), int(f[17])])
        except (OSError, ValueError, IndexError): continue
    for pid in set(known) - {p[0] for p in out}: del known[pid]
    return out, new, threads

def cores():
    out = []
    for line in read("/proc/stat").splitlines():
        if not line.startswith("cpu"): break
        f = [int(x) for x in line.split()[1:9]]
        out.append((sum(f), f[3] + f[4]))
    return out

def disks():
    where = {}
    for line in read("/proc/mounts").splitlines():
        f = line.split()
        if not f[0].startswith("/dev/"): continue
        part, at = os.path.basename(os.path.realpath(f[0])), f[1].replace("\\040", " ")
        if part not in where or len(at) < len(where[part]): where[part] = at        # One device can be mounted many times
    out = {}
    for line in read("/proc/diskstats").splitlines():
        f = line.split()
        base = f"/sys/block/{f[2]}"
        if not os.path.exists(base + "/device") or int(read(base + "/size") or 0) == 0: continue
        out[f[2]] = {"read": int(f[5]) * 512, "write": int(f[9]) * 512, "busy": int(f[12]), "count": int(f[3]) + int(f[7]), "wait": int(f[6]) + int(f[10]),
            "size": int(read(base + "/size")) * 512, "model": read(base + "/device/model").strip(), "spins": read(base + "/queue/rotational").strip() == "1" and read(base + "/removable").strip() == "0",
            "mounts": sorted({at for part, at in where.items() if part.startswith(f[2])}, key=len)[:4]}
    return out

def space(mounts):
    used = room = 0
    for at in mounts:
        try: s = os.statvfs(at)
        except OSError: continue
        used += (s.f_blocks - s.f_bfree) * s.f_frsize
        room += s.f_blocks * s.f_frsize
    return (used, room) if room else (None, None)

def address(name):
    import fcntl
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            return socket.inet_ntoa(fcntl.ioctl(s.fileno(), 0x8915, struct.pack("256s", name.encode()[:15]))[20:24])
    except OSError: return ""

def networks():
    out = {}
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, _, rest = line.partition(":")
        name, base = name.strip(), f"/sys/class/net/{name.strip()}"
        if not os.path.exists(base + "/device") or read(base + "/operstate").strip() != "up": continue
        f = rest.split()
        out[name] = {"down": int(f[0]), "up": int(f[8]), "speed": number(base + "/speed"), "wifi": os.path.exists(base + "/wireless"), "address": address(name)}
    return out

def cache(level):
    seen, total = set(), 0
    for at in glob.glob("/sys/devices/system/cpu/cpu[0-9]*/cache/index*"):
        if read(at + "/level").strip() != str(level): continue
        mark = (read(at + "/shared_cpu_list"), read(at + "/type"))
        if mark in seen: continue
        seen.add(mark)
        total += int(read(at + "/size").strip().rstrip("K") or 0) * 1024
    return total

def machine():
    info = read("/proc/cpuinfo")
    field = lambda n: next((l.split(":", 1)[1].strip() for l in info.splitlines() if l.startswith(n)), "")
    chips = {l.split(":")[1].strip() for l in info.splitlines() if l.startswith("physical id")}
    pairs = {read(p) for p in glob.glob("/sys/devices/system/cpu/cpu[0-9]*/topology/thread_siblings_list")}
    return {"model": field("model name"), "sockets": len(chips) or 1, "cores": len(pairs) or os.cpu_count(), "logical": os.cpu_count(),
        "top": number("/sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq", 1e6), "cache": [cache(1), cache(2), cache(3)]}

def main():
    ctypes.CDLL(None).prctl(1, 15)      # Leave together with Slosh, even if it was killed
    if os.getppid() == 1: return
    gpu, pc, every = Gpu(), machine(), max(float(sys.argv[1]) if len(sys.argv) > 1 else 1000, 500) / 1000
    then, cpu, disk, net = time.monotonic(), cores(), disks(), networks()
    first = processes(1, None)[1]       # Told together with the first numbers
    gpu.processes(1)
    time.sleep(0.3)
    while True:
        now = time.monotonic()
        gone, then = max(now - then, 0.001), now
        cpu2, disk2, net2 = cores(), disks(), networks()
        busy = [100 * (1 - (b[1] - a[1]) / max(b[0] - a[0], 1)) for a, b in zip(cpu, cpu2)]
        list, new, threads = processes(gone, gpu.processes(gone))
        mem = {}
        for line in read("/proc/meminfo").splitlines():
            key, _, value = line.partition(":")
            mem[key] = int(value.split()[0]) * 1024
        clocks = [c for c in (number(p, 1e6) for p in glob.glob("/sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq")) if c]
        drives = []
        for name, d in disk2.items():
            o = disk.get(name, d)
            used, room = space(d["mounts"])
            count = d["count"] - o["count"]
            drives.append({"name": name, "model": d["model"], "size": d["size"], "spins": d["spins"], "mounts": d["mounts"], "used": used, "room": room,
                "read": (d["read"] - o["read"]) / gone, "write": (d["write"] - o["write"]) / gone, "active": min((d["busy"] - o["busy"]) / gone / 10, 100), "wait": (d["wait"] - o["wait"]) / count if count > 0 else 0})
        nets = [{**n, "name": name, "down": max(n["down"] - net.get(name, n)["down"], 0) / gone, "up": max(n["up"] - net.get(name, n)["up"], 0) / gone, "gotAll": n["down"], "sentAll": n["up"]} for name, n in net2.items()]
        print(json.dumps({
            "pc": pc, "new": {**{p["pid"]: p for p in first}, **{p["pid"]: p for p in new}}, "procs": list,
            "cpu": {"load": busy[0], "cores": [round(b, 1) for b in busy[1:]], "clock": sum(clocks) / len(clocks) if clocks else None, "temp": number(stats.CPU_TEMP, 1000) if stats.CPU_TEMP else None,
                "threads": threads, "handles": int((read("/proc/sys/fs/file-nr") or "0").split()[0]), "uptime": float((read("/proc/uptime") or "0").split()[0])},
            "mem": {"total": mem["MemTotal"], "free": mem["MemAvailable"], "cached": mem["Cached"] + mem["Buffers"] + mem.get("SReclaimable", 0), "promised": mem["Committed_AS"], "limit": mem["CommitLimit"],
                "swapped": mem["SwapTotal"] - mem["SwapFree"], "swap": mem["SwapTotal"], "kernel": mem["Slab"] + mem["KernelStack"] + mem["PageTables"], "dirty": mem["Dirty"]},
            "disks": drives, "nets": nets, "gpu": gpu.sample()}, separators=(",", ":")), flush=True)
        cpu, disk, net, first = cpu2, disk2, net2, []
        time.sleep(max(every - (time.monotonic() - now), 0.2))

if __name__ == "__main__":
    try: main()
    except (BrokenPipeError, KeyboardInterrupt): pass
