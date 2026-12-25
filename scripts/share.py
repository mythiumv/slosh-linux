"""Links the apps you share into Slosh's microphone: share.py [app...]

An app is its program's name, as services/Audio.qml has it. Links from others are
taken away. Safe to run again whenever an app comes or goes."""
import json, subprocess, sys, time

def props(o): return (o.get("info") or {}).get("props") or {}
def app(p): return p.get("application.process.binary") or p.get("application.name") or p.get("node.name") or ""

def plan(objects, wanted):
    """Links to make, links to take away, and whether something is not ready yet"""
    kind = lambda name: [o for o in objects if o.get("type", "").endswith(":" + name)]
    nodes, names = {o["id"]: props(o) for o in kind("Node")}, {}
    for i, p in nodes.items(): names[p.get("node.name")] = i
    into, out, mix = (names.get("slosh_" + n) for n in ("share_in", "share_out", "mix_in"))
    if None in (into, out, mix): return [], [], True
    def ports(node, way):
        found = {}
        for o in kind("Port"):
            p = props(o)
            if p.get("node.id") == node and o["info"].get("direction") == way and not p.get("port.monitor"): found[p.get("audio.channel") or p.get("port.name")] = o["id"]
        return found
    want, late = set(), False
    apps = [i for i, p in nodes.items() if p.get("media.class") == "Stream/Output/Audio" and not str(p.get("node.name", "")).startswith("slosh_") and app(p) in wanted]
    for source, target in [(out, mix)] + [(i, into) for i in apps]:
        a, b = ports(source, "output"), ports(target, "input")
        late |= not a or not b
        # A single channel goes to both sides
        for channel, port in a.items(): want.update((port, t) for c, t in b.items() if c == channel or len(a) == 1 or len(b) == 1)
    have = {}
    for o in kind("Link"):
        i = o["info"]
        if i["input-node-id"] == into or i["output-node-id"] == out: have[i["output-port-id"], i["input-port-id"]] = o["id"]
    return sorted(want - set(have)), sorted(have[k] for k in set(have) - want), late

if __name__ == "__main__":
    until = time.monotonic() + 3
    while True:
        add, remove, late = plan(json.loads(subprocess.run(["pw-dump"], capture_output=True, text=True, check=True).stdout), set(sys.argv[1:]))
        for a, b in add: late |= subprocess.run(["pw-link", str(a), str(b)], capture_output=True).returncode != 0
        for link in remove: subprocess.run(["pw-link", "-d", str(link)], capture_output=True)
        if not late or time.monotonic() > until: break
        time.sleep(0.2)
