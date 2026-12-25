"""Makes Slosh's switcher the one KWin shows on Alt+Tab, or gives that back.
switcher.py on|off|check <look>   prints on, off, other or missing
check only takes over the first time, so a later choice in System Settings stays"""
import json, os, subprocess, sys

home = os.path.expanduser("~")
config = os.environ.get("XDG_CONFIG_HOME") or home + "/.config"
share = os.environ.get("XDG_DATA_HOME") or home + "/.local/share"
before = config + "/slosh/switcher-before"      # What was there, so it can come back

def read(key): return subprocess.run(["kreadconfig6", "--file", "kwinrc", "--group", "TabBox", "--key", key], capture_output=True, text=True).stdout.strip()
def write(**new):
    """Empty puts back KWin's own default"""
    changed = False
    for key, value in new.items():
        if read(key) == value: continue
        changed = True
        subprocess.run(["kwriteconfig6", "--file", "kwinrc", "--group", "TabBox", "--key", key, *([value] if value else ["--delete", ""])], check=True)
    if changed: subprocess.run(["busctl", "--user", "call", "org.kde.KWin", "/KWin", "org.kde.KWin", "reconfigure"], capture_output=True)

mode = sys.argv[1]
if len(sys.argv) > 2:
    os.makedirs(config + "/slosh", exist_ok=True)
    path = config + "/slosh/switcher.ini"
    with open(path + ".new", "w") as f: f.write(sys.argv[2])
    os.replace(path + ".new", path)
now = read("LayoutName")
peek = "true" if len(sys.argv) > 2 and 'peek="true"' in sys.argv[2] else "false"
if mode == "off":
    if os.path.exists(before):
        old = json.load(open(before))
        write(HighlightWindows=old["HighlightWindows"], **({"LayoutName": old["LayoutName"]} if now == "slosh" else {}))
        os.remove(before)
    print("off")
elif not os.path.exists(share + "/kwin/tabbox/slosh/metadata.json"): print("missing")
elif now != "slosh" and mode == "check" and os.path.exists(before): print("other")
else:
    if now != "slosh" or not os.path.exists(before):
        os.makedirs(config + "/slosh", exist_ok=True)
        with open(before, "w") as f: json.dump({"LayoutName": "" if now == "slosh" else now, "HighlightWindows": read("HighlightWindows")}, f)
    write(LayoutName="slosh", HighlightWindows=peek)
    print("on")
