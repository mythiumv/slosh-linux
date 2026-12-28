"""Registers Slosh's global shortcuts with KDE, which then calls it when one is pressed.
keys.py on <group,group...>   (any of the last column of ACTIONS)
keys.py off   gives the keys back to Plasma

Keys are only taken from Plasma's panel and only the first time. After that,
System Settings > Shortcuts > Slosh decides."""
import json, os, shutil, subprocess, sys

config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
before = config + "/slosh/keys-before.json"
META, SHIFT = 0x10000000, 0x02000000
SHIFTED = "!@#$%^&*("      # KWin goes by what a key types, here on a US keyboard
PRESENT, DEFAULT = 2, 8

def call(method, signature, *args):
    r = subprocess.run(["busctl", "--user", "--json=short", "--timeout=5", "call", "org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel", method, *([signature] if signature else []), *map(str, args)], capture_output=True, text=True)
    if r.returncode: return None
    return json.loads(r.stdout)["data"] if r.stdout.strip() else []
def ids(*i): return [4, *i]
def keys(list): return [len(list), *(x for k in list for x in (4, k, 0, 0, 0))]
def holders(key):
    found = call("globalShortcutsByKey", "(ai)(i)", 4, key, 0, 0, 0, 0)
    return found[0] if found else []

CTRL, ESC = 0x04000000, 0x01000000
# These only open what Slosh now has a better version of
GIVES = {"plasmashell", "org.kde.plasma.emojier.desktop"}
ACTIONS = [("super", "Super", [0x01000022], "super"), ("search", "Search", [META | ord("S")], "search"), ("clipboard", "Clipboard history", [META | ord("V")], "clipboard"),
    ("emoji", "Emoji", [META | ord(".")], "emoji"), ("wallpapers", "Wallpapers", [META | SHIFT | ord("W")], "wallpapers"),
    ("calendar", "Calendar and notifications", [META | ord("N")], "calendar"), ("tasks", "Task manager", [CTRL | SHIFT | ESC], "tasks")]
ACTIONS += [(f"app{n}", f"Pinned app {n}", [META | ord(str(n))], "apps") for n in range(1, 10)]
ACTIONS += [(f"desktop{n}", f"Go to desktop {n}", [META | SHIFT | ord(str(n)), META | ord(SHIFTED[n - 1])], "desktops") for n in range(1, 10)]

def save(saved):
    with open(before + ".new", "w") as f: json.dump(saved, f, indent=1)
    os.replace(before + ".new", before)

def on(wanted):
    saved = json.load(open(before)) if os.path.exists(before) else None
    if saved is None:
        os.makedirs(config + "/slosh", exist_ok=True)
        if os.path.exists(config + "/kglobalshortcutsrc"): shutil.copy2(config + "/kglobalshortcutsrc", config + "/slosh/kglobalshortcutsrc-before")
        saved = {"taken": {}, "done": []}
    busy = []
    for name, title, combos, kind in ACTIONS:
        me = ids("slosh", name, "Slosh", title)
        if kind not in wanted:
            call("setInactive", "as", *me)
            continue
        if name not in saved["done"]:
            for key in combos:
                for h in holders(key):
                    action, component = h[0], h[2]
                    if component == "slosh": continue
                    if component not in GIVES: busy.append((name, component, key)); continue
                    other = ids(component, action, h[3], h[1])
                    have = [k[0][0] for k in (call("shortcutKeys", "as", *other) or [[]])[0]]
                    saved["taken"].setdefault(action if component == "plasmashell" else component + " " + action, {"id": other[1:], "keys": have})
                    call("setForeignShortcutKeys", "asa(ai)", *other, *keys([k for k in have if k not in combos]))
            combos = [k for k in combos if (name, k) not in [(b[0], b[2]) for b in busy]]
            saved["done"].append(name)
        call("doRegister", "as", *me)
        call("setShortcutKeys", "asa(ai)u", *me, *keys(combos), DEFAULT)
        call("setShortcutKeys", "asa(ai)u", *me, *keys(combos), PRESENT)
    save(saved)
    return [f"{title} ({component})" for name, component, key in busy for n, title, *_ in ACTIONS if n == name]

def off():
    for name, title, combos, kind in ACTIONS:
        call("setInactive", "as", *ids("slosh", name, "Slosh", title))
        call("unregister", "ss", "slosh", name)
    if os.path.exists(before):
        # What KDE did not take back stays saved for the next time
        left = {n: t for n, t in json.load(open(before))["taken"].items() if call("setForeignShortcutKeys", "asa(ai)", *ids(*t["id"]), *keys(t["keys"])) is None}
        if left: save({"taken": left, "done": []})
        else: os.remove(before)
    return []

if __name__ == "__main__":
    # Without an answer, as outside Plasma, nothing may count as taken or given back.
    # Three tries, as KDE can be slow right after logging in.
    if all(call("allComponents", "") is None for _ in range(3)): sys.exit("KDE's shortcuts do not answer, so they were left alone.")
    print(json.dumps(on(sys.argv[2].split(",")) if sys.argv[1] == "on" else off()))
