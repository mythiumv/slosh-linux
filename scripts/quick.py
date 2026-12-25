"""Prints what quick settings cannot read by itself: screen brightness and night light"""
import json, subprocess

def get(name, path, interface, key):
    try:
        r = subprocess.run(["busctl", "--user", "--json=short", "--timeout=2", "get-property", name, path, interface, key], capture_output=True, text=True, timeout=4)
        return json.loads(r.stdout)["data"]
    except (ValueError, KeyError, OSError, subprocess.TimeoutExpired):
        return None

B, N = "org.kde.ScreenBrightness", ("org.kde.KWin.NightLight", "/org/kde/KWin/NightLight", "org.kde.KWin.NightLight")
screens = []
for d in get(B, "/org/kde/ScreenBrightness", B, "DisplaysDBusNames") or []:
    path = "/org/kde/ScreenBrightness/" + d
    now, most = (get(B, path, B + ".Display", k) for k in ("Brightness", "MaxBrightness"))
    if now is not None and most: screens.append({"path": path, "now": now, "max": most})
print(json.dumps({"screens": screens, "night": {k: bool(get(*N, k)) for k in ("available", "enabled", "running")}}))
