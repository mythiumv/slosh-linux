"""look.json, which the desktop theme follows. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/look.py"
"""
import os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
F = S + "/cfg/look.json"
def look(): return json.load(open(F))
def put(k, v): call("slosh", "set", k, json.dumps(v))
KEYS = "accent pillColor pillGradient pillColor2 pillOpacity corner blur sheen borderWidth borderColor textColor dimColor panelColor cardColor panelOpacity panelCorner titleButtons warnColor animations speed bounce blob blobColor blobAccent blobOpacity blobInset blobLead blobTrail blobThin press font fontScale".split()
d = look(); ok("written at start with every key", d["version"] == 1 and not [k for k in KEYS if k not in d["values"]], [k for k in KEYS if k not in d["values"]])
ok("nothing private in it", not [k for k in ("actions", "custom", "pinned", "shareApps") if k in d["values"]])
a = os.stat(F); time.sleep(1.5); b = os.stat(F); ok("left alone while nothing changes", a.st_mtime_ns == b.st_mtime_ns and a.st_ino == b.st_ino)
put("accent", "#ff8800"); time.sleep(.4); ok("follows a change", look()["values"]["accent"] == "#ff8800", look()["values"]["accent"]); ok("as a new file, never half of one", os.stat(F).st_ino != b.st_ino)
torn = seen = 0; last = None
p = subprocess.Popen(["bash", "-c", f"for i in $(seq 0 40); do qs -p '{D}' ipc call slosh set corner $i; done"], env=env, stdout=subprocess.DEVNULL)
while p.poll() is None:
    try: v = look()["values"]["corner"]
    except ValueError: torn += 1; continue
    seen += v != last; last = v
time.sleep(.4); ok("whole at every moment of a drag", not torn and look()["values"]["corner"] == 40 and seen > 2, (torn, seen, look()["values"]["corner"]))
subprocess.run(["python3", "-c", f"import zlib,struct\nw=64\nraw=b''.join(b'\\0'+bytes([20,60,220])*w for _ in range(w))\nc=lambda t,d: struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))\nopen('{S}/blue.png','wb').write(b'\\x89PNG\\r\\n\\x1a\\n'+c(b'IHDR',struct.pack('>IIBBBBB',w,w,8,2,0,0,0))+c(b'IDAT',zlib.compress(raw))+c(b'IEND',b''))"], check=True)
song = subprocess.Popen([sys.executable, D + "/tests/song.py", "alpha:Song:Playing"], stdin=subprocess.PIPE, env=dict(env, SONG_ART=f"file://{S}/blue.png")); put("accentSource", "album art"); time.sleep(3)
c = look()["values"]["accent"]; ok("an accent from album art is the one in use", int(c[5:7], 16) > int(c[1:3], 16) + 60, c); song.kill()
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
