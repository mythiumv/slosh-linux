"""Prints one JSON line of system readings per interval. Missing readings are null.
Going through every process is most of the work, so that is only done while
"all" was the last thing read from stdin, not "some"."""
import ctypes
import glob
import json
import os
import select
import sys
import time

INTERVAL = max(float(sys.argv[1]) if len(sys.argv) > 1 else 1000, 250) / 1000
TICKS = os.sysconf("SC_CLK_TCK")
PAGE = os.sysconf("SC_PAGE_SIZE")


def read(path):
    try:
        with open(path) as f:
            return f.read()
    except (OSError, UnicodeDecodeError):
        return ""


def number(path, scale=1):
    try:
        return int(read(path)) / scale
    except ValueError:
        return None


class Nvidia:
    """NVIDIA's own library, so no process has to start for every reading."""

    class Memory(ctypes.Structure):
        _fields_ = [(n, ctypes.c_ulonglong) for n in ("total", "free", "used")]

    class Use(ctypes.Structure):
        _fields_ = [("gpu", ctypes.c_uint), ("memory", ctypes.c_uint)]

    def __init__(self):
        self.lib = ctypes.CDLL("libnvidia-ml.so.1")
        self.card = ctypes.c_void_p()
        if self.lib.nvmlInit_v2() or self.lib.nvmlDeviceGetHandleByIndex_v2(0, ctypes.byref(self.card)):
            raise OSError("no NVIDIA card")

    def get(self, name, *args, kind=ctypes.c_uint):
        out = kind()
        failed = getattr(self.lib, name)(self.card, *args, ctypes.byref(out))
        return None if failed else out

    def sample(self):
        def value(name, *args, scale=1):
            out = self.get(name, *args)
            return None if out is None else out.value / scale

        use = self.get("nvmlDeviceGetUtilizationRates", kind=self.Use)
        memory = self.get("nvmlDeviceGetMemoryInfo", kind=self.Memory)
        return {
            "load": use and use.gpu,
            "clock": value("nvmlDeviceGetClockInfo", 0, scale=1000),
            "memClock": value("nvmlDeviceGetClockInfo", 2, scale=1000),
            "temp": value("nvmlDeviceGetTemperature", 0),
            "power": value("nvmlDeviceGetPowerUsage", scale=1000),
            "fan": value("nvmlDeviceGetFanSpeed"),
            "used": memory and memory.used / 2**30,
            "total": memory and memory.total / 2**30,
        }


class Amd:
    def __init__(self):
        cards = [p for p in glob.glob("/sys/class/drm/card*/device") if os.path.exists(p + "/gpu_busy_percent")]
        if not cards:
            raise OSError("no AMD card")
        # The one with the most memory, so a real card wins over the CPU's own
        self.dir = max(cards, key=lambda p: number(p + "/mem_info_vram_total") or 0)
        self.hw = (glob.glob(self.dir + "/hwmon/hwmon*") or [""])[0]

    def sample(self):
        fan, top = number(self.hw + "/pwm1"), number(self.hw + "/pwm1_max") or 255
        return {
            "load": number(self.dir + "/gpu_busy_percent"),
            "clock": number(self.hw + "/freq1_input", 1e9),
            "memClock": number(self.hw + "/freq2_input", 1e9),
            "temp": number(self.hw + "/temp1_input", 1000),
            "power": number(self.hw + "/power1_average", 1e6) or number(self.hw + "/power1_input", 1e6),
            "fan": None if fan is None else fan * 100 / top,
            "used": number(self.dir + "/mem_info_vram_used", 2**30),
            "total": number(self.dir + "/mem_info_vram_total", 2**30),
        }


def find_gpu():
    for kind in (Nvidia, Amd):
        try:
            return kind()
        except (OSError, AttributeError):
            pass
    return None


def sensor(names):
    for path in glob.glob("/sys/class/hwmon/hwmon*"):
        if read(path + "/name").strip() in names:
            return path + "/temp1_input"
    return ""


CPU_TEMP = sensor(("k10temp", "zenpower", "coretemp", "cpu_thermal"))
DISK_TEMP = sensor(("nvme", "drivetemp"))


def cpu_times():
    fields = [int(x) for x in read("/proc/stat").split("\n", 1)[0].split()[1:9]]
    return sum(fields), fields[3] + fields[4]


def network():
    down = up = 0
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, _, rest = line.partition(":")
        # Only real adapters, or VPN and container traffic counts twice
        if os.path.exists(f"/sys/class/net/{name.strip()}/device"):
            fields = rest.split()
            down += int(fields[0])
            up += int(fields[8])
    return down, up


def disks():
    got = wrote = busy = 0
    for line in read("/proc/diskstats").splitlines():
        f = line.split()
        if os.path.exists(f"/sys/block/{f[2]}/device"):
            got += int(f[5]) * 512
            wrote += int(f[9]) * 512
            busy = max(busy, int(f[12]))
    return got, wrote, busy


def processes():
    found = {}
    for pid in os.listdir("/proc"):
        if pid.isdigit():
            text = read(f"/proc/{pid}/stat")
            if text:
                # Names can hold spaces and brackets, so split after the last one
                name = text[text.find("(") + 1:text.rfind(")")]
                f = text[text.rfind(")") + 2:].split()
                found[pid] = (name, int(f[11]) + int(f[12]), int(f[21]) * PAGE)
    return found


def top(amounts):
    totals = {}
    for name, amount in amounts:
        totals[name] = totals.get(name, 0) + amount
    return [[n, a] for n, a in sorted(totals.items(), key=lambda x: -x[1])[:4] if a > 0]


def main():
    # Leave together with Slosh, even if it was killed
    ctypes.CDLL(None).prctl(1, 15)
    if os.getppid() == 1:
        return
    gpu = find_gpu()
    cores = os.cpu_count() or 1
    then, cpu, net, disk, procs = time.monotonic(), cpu_times(), network(), disks(), processes()
    received, full, count, tops = 0, True, len(procs), ([], [])
    time.sleep(0.25)
    while True:
        now, cpu2, net2, disk2, procs2 = time.monotonic(), cpu_times(), network(), disks(), processes() if full else None
        gone = max(now - then, 0.001)
        total = max(cpu2[0] - cpu[0], 1)
        mem = {}
        for line in read("/proc/meminfo").splitlines():
            key, _, value = line.partition(":")
            mem[key] = int(value.split()[0]) / 2**20
        clocks = [c for c in (number(p, 1e6) for p in glob.glob(
            "/sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq")) if c]
        space = os.statvfs("/")
        down, up = (max(b - a, 0) / gone for a, b in zip(net, net2))
        received += down * gone
        if procs and procs2:
            count = len(procs2)
            tops = (top((n, 100 * (t - procs[p][1]) / TICKS / gone / cores)
                        for p, (n, t, _) in procs2.items() if p in procs and procs[p][0] == n),
                    top((n, m / 2**30) for n, _, m in procs2.values()))
        print(json.dumps({
            "cpu": {
                "load": 100 * (1 - (cpu2[1] - cpu[1]) / total),
                "clock": sum(clocks) / len(clocks) if clocks else None,
                "fastest": max(clocks, default=None),
                "temp": number(CPU_TEMP, 1000) if CPU_TEMP else None,
                "processes": count,
                "uptime": float((read("/proc/uptime") or "0").split()[0]),
            },
            "gpu": gpu.sample() if gpu else None,
            "ram": {
                "used": mem["MemTotal"] - mem["MemAvailable"], "total": mem["MemTotal"],
                "swapUsed": mem["SwapTotal"] - mem["SwapFree"], "swapTotal": mem["SwapTotal"],
            },
            "net": {"down": down, "up": up, "received": received},
            "disk": {
                "used": (space.f_blocks - space.f_bfree) * space.f_frsize / 2**30,
                "total": space.f_blocks * space.f_frsize / 2**30,
                "read": max(disk2[0] - disk[0], 0) / gone, "write": max(disk2[1] - disk[1], 0) / gone,
                "active": min(max(disk2[2] - disk[2], 0) / gone / 10, 100),
                "temp": number(DISK_TEMP, 1000) if DISK_TEMP else None,
            },
            "topCpu": tops[0], "topRam": tops[1],
        }), flush=True)
        then, cpu, net, disk, procs = now, cpu2, net2, disk2, procs2
        if select.select([0], [], [], INTERVAL)[0]:
            said = os.read(0, 100).split()
            if not said:
                return
            full = said[-1] == b"all"
            if full:        # Soon, for whoever just opened the list
                then, cpu, net, disk, procs = time.monotonic(), cpu_times(), network(), disks(), processes()
                time.sleep(0.25)
            else:
                time.sleep(INTERVAL)


if __name__ == "__main__":      # procs.py borrows from this file
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        pass
