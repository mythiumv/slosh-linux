"""NVIDIA digital vibrance, straight from the driver, as nvidia-settings only does it on X11.
vibrance.py           prints {"ok", "outputs", "value"}
vibrance.py keep <value>   sets it only where it is something else
vibrance.py <value>   sets it on every active output, -1024 to 1023; 0 changes nothing

Uses /dev/nvidia-modeset the way NVIDIA's open kernel module source describes it
(nvkms-api.h). The driver turns away anything of the wrong size or version, and
this only writes after the driver confirmed the attribute is vibrance by its range.
"""
import fcntl, json, os, re, struct, sys
from ctypes import addressof, create_string_buffer

IOCTL = 3 << 30 | 16 << 16 | ord("m") << 8      # _IOWR('m', 0, 16 bytes)
ALLOC, DISP, CONNECTOR, SET, GET, RANGE = 0, 2, 3, 21, 22, 23
VIBRANCE = 10
LOW, HIGH = -1024, 1023


class Unsupported(Exception):
    pass


def ask(fd, command, request, size):
    """Sends a request and returns the whole answer, or None when it was refused"""
    memory = create_string_buffer(request, max(size, len(request)))
    try:
        fcntl.ioctl(fd, IOCTL, struct.pack("IIQ", command, size, addressof(memory)))
    except OSError:
        return None
    return memory.raw


def outputs(fd):
    """(device, disp, dpy) of every connector"""
    try:
        version = re.search(r"(?:x86_64|aarch64|Module)\s+(\d+\.\d+(?:\.\d+)?)\s", open("/proc/driver/nvidia/version").read())[1]
    except (OSError, TypeError):
        raise Unsupported("No NVIDIA driver")
    found, opened = [], False
    for gpu in range(len(os.listdir("/proc/driver/nvidia/gpus"))):
        # Version, GPU and MIG id, two flags, and 16 empty registry keys
        request = struct.pack("32sII??2x576x", version.encode(), gpu, 0, True, False)
        start = (len(request) + 7) // 8 * 8
        # The answer grows between versions; only its first fields matter
        for size in ([outputs.size] if outputs.size else range(start + 64, start + 4096, 8)):
            answer = ask(fd, ALLOC, request, size)
            if answer: outputs.size = size; break
        else: continue
        opened = True
        status, device, _, disps = struct.unpack_from("4I", answer, start)
        if status or not 0 < disps <= 8: continue
        for disp in struct.unpack_from(f"{disps}I", answer, start + 16):
            answer = ask(fd, DISP, struct.pack("II", device, disp), 172)
            if not answer: continue
            count = struct.unpack_from("I", answer, 24)[0]
            for connector in struct.unpack_from(f"{min(count, 16)}I", answer, 28):
                answer = ask(fd, CONNECTOR, struct.pack("III", device, disp, connector), 44)
                if answer: found.append((device, disp, struct.unpack_from("I", answer, 12)[0]))
    if not opened: raise Unsupported("This driver version is not supported")
    return found
outputs.size = 0


def main():
    want = int(sys.argv[-1]) if len(sys.argv) > 1 else None
    keep = "keep" in sys.argv
    try: fd = os.open("/dev/nvidia-modeset", os.O_RDWR | os.O_CLOEXEC)
    except OSError: raise Unsupported("Needs an NVIDIA card and driver")
    values = []
    for output in outputs(fd):
        request = struct.pack("4I", *output, VIBRANCE)
        answer = ask(fd, RANGE, request, 40)        # Refused while nothing is connected
        if not answer or struct.unpack_from("qq", answer, 24) != (LOW, HIGH): continue
        if want is not None and keep:
            answer = ask(fd, GET, request, 24)
            if answer and struct.unpack_from("q", answer, 16)[0] == want: values.append(want); continue
        if want is not None:
            ask(fd, SET, struct.pack("4Iq", *output, VIBRANCE, min(max(want, LOW), HIGH)), 32)
        answer = ask(fd, GET, request, 24)
        if answer: values.append(struct.unpack_from("q", answer, 16)[0])
    if not values: raise Unsupported("No screen offers it")
    return {"ok": True, "outputs": len(values), "value": values[0]}


if __name__ == "__main__":
    try: print(json.dumps(main()))
    except Unsupported as e: print(json.dumps({"ok": False, "why": str(e)}))
