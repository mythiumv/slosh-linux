"""Clipboard history and pasting. Only for a session of its own, with a history of its own:
tests/nested.sh 1 "python3 $PWD/tests/clips.py history|popup|limits|paste|slow|together|apps|lend|still"
SLOSH_X=1 tests/nested.sh 1 "python3 $PWD/tests/clips.py x11"
SLOSH_CHECKS=A=1 tests/nested.sh 1 "python3 $PWD/tests/clips.py rights"
"""
import os, sys
if len(sys.argv) > 1 and sys.argv[1] == "pad":
    # Another app: F5 copies the next thing on its list, and what is typed or pasted goes to a file
    import gi, json
    gi.require_version("Gtk", "4.0")
    from gi.repository import Gtk, Gdk, GLib
    folder, name = sys.argv[2], sys.argv[3]
    def start(app):
        w = Gtk.ApplicationWindow(application=app, title=name, default_width=500, default_height=300); t = Gtk.TextView(); w.set_child(t)
        def changed(b): open(f"{folder}/{name}.txt", "w").write(b.get_property("text"))
        t.get_buffer().connect("changed", changed)
        keys = Gtk.EventControllerKey(propagation_phase=Gtk.PropagationPhase.CAPTURE)
        def key(c, k, code, mods):
            if name.startswith("Deaf") and k in (Gdk.KEY_v, Gdk.KEY_V) and mods & Gdk.ModifierType.CONTROL_MASK:     # Not ready for keys at once, or never
                w.presses = getattr(w, "presses", 0) + 1
                if name == "Deaf" or w.presses < 2: return True
            if k != Gdk.KEY_F5: return False
            kind, what = json.load(open(f"{folder}/copy.json")); raw = lambda m, d: Gdk.ContentProvider.new_for_bytes(m, GLib.Bytes.new(d))
            text = lambda s: Gdk.ContentProvider.new_for_value(s)
            clip = w.get_clipboard()
            clip.set_content({"text": lambda: text(what), "image": lambda: raw("image/png", open(what, "rb").read()), "files": lambda: raw("text/uri-list", what.encode()),
                "secret": lambda: Gdk.ContentProvider.new_union([text(what), raw("x-kde-passwordManagerHint", b"secret")])}[kind]())
            return True
        keys.connect("key-pressed", key); w.add_controller(keys); w.present()
    app = Gtk.Application(application_id="org.slosh." + name); app.connect("activate", start); app.run(None); sys.exit()

PART = sys.argv[1] if len(sys.argv) > 1 else "history"
import subprocess, tempfile, time, json, re, zlib, struct
D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.environ["XDG_DATA_HOME"]
if "nested" not in DATA or os.path.lexists(DATA + "/slosh"): sys.exit("Not a session of its own")
B = tempfile.mkdtemp(prefix="slosh-bin-"); os.environ["SLOSH_BIN"] = B
def build():
    for n in ("paste", "clip"): subprocess.run(["gcc", "-O2", "-o", f"{B}/slosh-{n}", f"{D}/paste/{n}.c", "-lwayland-client"], check=True)
if PART != "missing": build()
if PART == "rights":        # With KWin's own rules. 6.8 asks for nothing; before that it looks for a .desktop file
    os.unlink(DATA + "/applications"); os.makedirs(DATA + "/applications"); r = subprocess.run([B + "/slosh-paste"]).returncode
    print("ok   KWin lets the helper press keys" if r == 0 else "FAIL KWin refuses the helper"); sys.exit(bool(r))
# mouse.py keeps what it needs in env, SLOSH_BIN comes along
exec(open(D + "/tests/mouse.py").read().split("pills=st()")[0].replace("os.path.abspath(__file__)", repr(D + "/tests/mouse.py")))
SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def put(k, v, wait=.5): call("slosh", "set", k, json.dumps(v)); time.sleep(wait)
def clips(what="", value=""): return json.loads(call("probe", "act", "clips", what, value))
def paste(what="", value=""): return json.loads(call("probe", "act", "paste", what, value))
def part(): return json.loads(call("probe", "part", "clipboard"))
def row(i): return json.loads(call("probe", "act", "clipboard", "row", str(i)))
def names(): return [e.get("text", e["kind"]) for e in clips()["entries"]]
def key(*c, wait=250): mouse(" ".join(f"k {x} w 30" for x in c) + f" w {wait}")
def typed(word): key(*[dict(zip("qwertyuiopasdfghjklzxcvbnm", [*range(16, 26), *range(30, 39), *range(44, 51)]))[c] for c in word])
ESC, ENTER, F5, DOWN, UP, DELETE, HOME = 1, 28, 63, 108, 103, 111, 102
def at(x, y): return f"m {x - 6} {y} w 60 m {x} {y} "
def popup():
    call("slosh", "clipboard"); time.sleep(.7)
pads = {}
def pad(name="Pad", **more):
    p = pads[name] = subprocess.Popen([sys.executable, D + "/tests/clips.py", "pad", S, name], env=dict(env, **more), stderr=subprocess.DEVNULL); t = time.time()
    while not json.loads(call("probe", "task", name) or "null") and time.time() - t < 8: time.sleep(.2)
    time.sleep(.6); return p
def copy(kind, what, wait=.6): json.dump([kind, what], open(S + "/copy.json", "w")); key(F5); time.sleep(wait)
def got(name="Pad"):
    try: return open(f"{S}/{name}.txt").read()
    except OSError: return ""
def picture(path, w, h):
    raw = b"".join(b"\0" + b"".join(bytes((x * 255 // w, y * 255 // h, 128)) for x in range(w)) for y in range(h))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
picture(S + "/pic.png", 320, 200)
FOLDER = DATA + "/slosh/clipboard"
def stored(): return {f for f in os.listdir(FOLDER) if f != "index.json"}

if PART == "history":
    pad(); copy("text", "first words"); copy("text", "second\nwith \"two\" lines \\ and ü 🙂"); s = clips()
    ok("copied text is kept, newest first", names() == ["second\nwith \"two\" lines \\ and ü 🙂", "first words"], s)
    copy("text", "first words"); ok("the same again only moves up", names()[0] == "first words" and len(names()) == 2, names())
    copy("secret", "hunter2 is my password"); ok("a password is left out", len(names()) == 2 and clips()["last"] == "secret", clips())
    ok("and is nowhere on the disk", not any(b"hunter2" in open(f"{FOLDER}/{f}", "rb").read() for f in os.listdir(FOLDER)))
    copy("text", "  \n "); ok("nor are blanks", len(names()) == 2, names())
    long = "long line " * 30000; copy("text", long, 1); e = clips()["entries"][0]; ok("long text is kept whole, shown short", e["size"] == len(long) and len(e["text"]) == 2000 and open(f"{FOLDER}/{e['id']}").read() == long, (e["size"], len(e["text"])))
    copy("image", S + "/pic.png", 1); e = clips()["entries"][0]; ok("a picture is kept", e["kind"] == "image" and (e["w"], e["h"]) == (320, 200), e)
    copy("files", "file:///usr/share/a%20b.txt\r\nfile:///usr/lib\r\n"); e = clips()["entries"][0]; ok("files are kept as files", e["kind"] == "files" and e["text"] == "/usr/share/a b.txt\n/usr/lib", e)
    ok("only you can read it", oct(os.stat(FOLDER).st_mode)[-3:] == "700" and all(oct(os.stat(f"{FOLDER}/{f}").st_mode)[-2:] == "00" for f in stored()))
    put("clipsImages", False, 1); n = len(names()); picture(S + "/pic2.png", 50, 60); copy("image", S + "/pic2.png", 1); ok("pictures can be left out", len(names()) == n, names()); put("clipsImages", True, 1)
    copy("text", "stays after its app"); pads["Pad"].kill(); time.sleep(1.2)
    pad("Second"); mouse("h 29 w 30 k 47 w 30 r 29 w 500"); ok("what you copied outlives its app", got("Second") == "stays after its app", got("Second"))
    copy("secret", "gone with its app"); pads["Second"].kill(); time.sleep(1.2); pad("Third"); mouse("h 29 w 30 k 47 w 30 r 29 w 500"); ok("but a password does not", got("Third") == "", got("Third"))
    before = names(); q.terminate(); q.wait(); time.sleep(.5); open(FOLDER + "/0123456789abcdef", "w").write("lost")
    q = subprocess.Popen(["qs", "-p", D], env=env, stdout=open(S + "/mouse.txt", "a"), stderr=subprocess.STDOUT); time.sleep(4); ok("it is still there after a restart", names()[-len(before):] == before or sorted(names()) == sorted(before), (len(before), names()))
    ok("and strays are thrown away", stored() == {e["id"] for e in clips()["entries"]}, stored())
    put("clipsOn", False, 1); n = len(names()); copy("text", "not this"); ok("turned off it watches nothing", not clips()["watching"] and len(names()) == n, clips()); popup(); ok("and the popup says so", part()["open"], part()); key(ESC); put("clipsOn", True, 1); ok("on again it does", clips()["watching"], clips())

if PART == "popup":
    pad()
    for t in ("apple pie recipe", "banana bread", "https://example.org/a/long/link", "cherry cake"): copy("text", t, .35)
    copy("image", S + "/pic.png", .8); popup(); s = part(); shot("c-popup")
    ok("the popup opens on the newest", s["open"] and s["index"] == 0 and s["found"][0][0] == "image" and len(s["found"]) == 5, s)
    key(DOWN); key(DOWN); ok("arrows move", part()["index"] == 2, part()["index"]); key(UP); key(UP); key(UP); ok("and go round", part()["index"] == 4, part()["index"])
    typed("banana"); s = part(); shot("c-search"); ok("typing searches", s["query"] == "banana" and [f[1] for f in s["found"]] == ["banana bread"], s)
    key(*[14] * 6); typed("zzz"); ok("and says when there is nothing", part()["empty"] == "Nothing found", part()); shot("c-none"); key(14, 14, 14); typed("picture"); ok("pictures can be found too", [f[0] for f in part()["found"]] == ["image"], part()); key(*[14] * 7)
    r = row(3); mouse(at(r['x'] + 100, r['y'] + r['h'] / 2) + f"w 200"); s = part(); shot("c-hover"); ok("pointing at a row picks it", s["index"] == 3, s["index"])
    mouse("h 29 w 20 k 25 w 20 r 29 w 300"); s = part(); shot("c-pin"); ok("Ctrl+P pins it to the top", s["found"][0][2] and s["found"][0][1] == "banana bread", s["found"])
    r = row(1); mouse(at(r['x'] + r['w'] - 50, r['y'] + r['h'] / 2) + f"w 200 d 272 w 40 u 272 w 300"); ok("and so does its button", [f[2] for f in part()["found"]][:3] == [True, True, False], part()["found"])
    n = len(part()["found"])
    r = row(2); mouse(at(r['x'] + 100, r['y'] + r['h'] / 2) + f"w 200"); gone = part()["found"][part()["index"]]; key(DELETE); s = part(); ok("Delete forgets one", len(s["found"]) == n - 1 and gone not in s["found"] and s["open"], (gone, s["found"]))
    r = row(len(s["found"]) - 1); mouse(at(r['x'] + r['w'] - 22, r['y'] + r['h'] / 2) + f"w 200 d 272 w 40 u 272 w 300"); ok("its button too", len(part()["found"]) == n - 2, part()["found"])
    c = json.loads(call("probe", "act", "clipboard", "clear", "")); mouse(f"m {c['x']} {c['y']} w 100 d 272 w 40 u 272 w 300"); s = part(); shot("c-sure"); ok("clearing asks first", s["sure"] and len(s["found"]) == n - 2, s)
    c = json.loads(call("probe", "act", "clipboard", "clear", "")); mouse(f"m {c['x']} {c['y']} w 100 d 272 w 40 u 272 w 500"); s = part(); ok("then keeps only what is pinned", [f[1] for f in s["found"]] == ["banana bread"] or all(f[2] for f in s["found"]), s["found"])
    time.sleep(.5); ok("and its files are gone", stored() == {e["id"] for e in clips()["entries"]}, stored()); key(ESC); ok("Escape closes it", not part()["open"])
    mouse("h 125 w 40 k 47 w 40 r 125 w 700"); ok("Super+V opens it", part()["open"], part()); mouse("h 125 w 40 k 47 w 40 r 125 w 500"); ok("and closes it", not part()["open"], part())

if PART == "limits":
    pad(); put("clipsMax", 5)
    for i in range(8): copy("text", f"number {i}", .3)
    ok("it keeps as many as you want", names() == [f"number {i}" for i in range(7, 2, -1)] and len(stored()) == 5, names())
    clips("pin", "number 3"); [copy("text", f"later {i}", .3) for i in range(6)]; ok("pinned ones stay and do not count", "number 3" in names() and len(names()) == 6, names())
    put("clipsMax", 5); put("clipsMax", 500, .2)
    for i in range(12): subprocess.run([B + "/slosh-clip", "say", f"many {i}"], env=env); time.sleep(.05)
    time.sleep(.6); ok("quick copies end on the last", names()[0] == "many 11", names()[:3])
    # A long history, straight from the disk
    q.terminate(); q.wait(); time.sleep(.4); L = []
    for i in range(500): h = f"{i:016x}"; open(f"{FOLDER}/{h}", "w").write(f"entry {i} words"); L.append(dict(id=h, kind="text", text=f"entry {i} words", size=9, pin=False, at=i))
    json.dump(L, open(FOLDER + "/index.json", "w"))
    q = subprocess.Popen(["qs", "-p", D], env=env, stdout=open(S + "/mouse.txt", "a"), stderr=subprocess.STDOUT); time.sleep(4); t = time.time(); popup(); s = part(); ok("500 entries open at once", len(s["found"]) == 500 and s["built"] < 25, (len(s["found"]), s["built"]))
    for _ in range(12): key(109, wait=20)
    time.sleep(.3); s = part(); shot("c-far"); ok("and scroll along", s["index"] > 60 and s["built"] < 25, (s["index"], s["built"])); r = row(s["index"]); typed("ords"); ok("search goes through all", len(part()["found"]) >= 499, (part()["query"], len(part()["found"]))); key(ESC)
    put("clipsWidth", 700); put("clipsRows", 14); popup(); shot("c-wide"); ok("size follows the settings", row(0)["w"] == 700 - 16, row(0)); key(ESC)

if PART == "paste":
    pad(); copy("text", "older text"); copy("text", "newer text"); popup(); key(DOWN, ENTER, wait=900); ok("Enter pastes into the app you were in", got() == "older text", (got(), paste()))
    popup(); key(ENTER, wait=900); ok("again, with its text on top", got() == "older text" * 2, got()); ok("the popup is gone and the app has the keyboard", not part()["open"] and (key(30) or got().endswith("a")), got())
    popup(); r = row(1); mouse(at(r['x'] + 90, r['y'] + 20) + f"w 150 d 272 w 40 u 272 w 900"); ok("a click pastes too", got().endswith("anewer text"), got())
    n = got(); put("autoPaste", False); popup(); shot("c-copies"); key(DOWN, ENTER, wait=700); ok("without auto paste it only copies", got() == n and names()[0] == "older text", (got(), names())); mouse("h 29 w 30 k 47 w 30 r 29 w 400"); ok("ready for Ctrl+V", got() == n + "older text", got()); put("autoPaste", True)
    put("pasteDelay", 500); popup(); t = time.time(); key(ENTER, wait=250); early = got(); time.sleep(.9); ok("the wait can be longer", early == n + "older text" and got() == early + "older text", (early, got())); put("pasteDelay", 0); popup(); key(ENTER, wait=700); ok("or none", got().count("older text") == 5, got()); put("pasteDelay", 60)
    # The empty desktop
    pads["Pad"].kill(); w.kill(); time.sleep(1); popup(); key(ENTER, wait=2200); s = paste(); ok("with no window it stays on the clipboard", s["last"] == "copied" and not s["busy"], s)
    # The helper goes missing
    pad("Late"); os.rename(B + "/slosh-paste", B + "/away"); popup(); s = part(); shot("c-missing"); ok("without its helper the popup says so", "Only copies" in s["warning"], s); key(ENTER, wait=700); ok("and copies", got("Late") == "" and paste()["last"] == "copied", (got("Late"), paste()))
    os.rename(B + "/away", B + "/slosh-paste"); popup(); ok("until it is back", part()["warning"] == "", part()); key(ENTER, wait=900); ok("then it pastes", got("Late") == "older text", (got("Late"), paste()))
    open(B + "/slosh-paste", "w").write("#!/bin/sh\nexit 2\n"); popup(); key(ENTER, wait=900); s = paste(); ok("a KWin that refuses is said too", "KWin" in s["problem"] and s["last"] == "copied", s)

if PART == "lend":
    pad(); copy("text", "mine before"); n = names(); paste("text", "🙂"); time.sleep(1.6); ok("words are pasted", got() == "🙂", (got(), paste()))
    mouse("h 29 w 30 k 47 w 30 r 29 w 400"); ok("and your clipboard is back", got() == "🙂mine before", got()); ok("without a trace in the history", names() == n, names())
    for e in "👍🏽🎉❤": paste("text", e); time.sleep(.9) if e != "🏽" else None
    ok("a few in a row", all(x in got() for x in "🎉❤"), got()); mouse("h 29 w 30 k 47 w 30 r 29 w 400"); ok("still yours after", got().endswith("mine before"), got())
    copy("image", S + "/pic.png", 1); paste("text", "x"); time.sleep(1.6); n = clips()["entries"][0]
    kinds = subprocess.run([sys.executable, "-c", 'import gi,sys\ngi.require_version("Gtk","4.0")\nfrom gi.repository import Gtk,Gdk,GLib\ndef go(a):\n w=Gtk.ApplicationWindow(application=a,title="Asks"); w.present()\n def r():\n  c=w.get_clipboard()\n  def done(c,x):\n   t=c.read_texture_finish(x); print(t.get_width(),t.get_height(),flush=True); a.quit()\n  c.read_texture_async(None,done)\n GLib.timeout_add(900,r)\na=Gtk.Application(); a.connect("activate",go); a.run(None)'], env=env, capture_output=True, text=True, timeout=10).stdout.strip()
    ok("a picture comes back as a picture", kinds == "320 200" and n["kind"] == "image", (kinds, n))
    put("autoPaste", False); time.sleep(.3); b = got(); paste("text", "🎈"); time.sleep(.6); ok("without auto paste the words are copied", got() == b and names()[0] == "🎈", names()[:2])

if PART == "together":      # The emoji popup with the real helper
    def emoji(): return json.loads(call("probe", "part", "emoji"))
    pad(); copy("text", "mine"); call("slosh", "emoji"); time.sleep(1.5); typed("pizza"); key(ENTER); time.sleep(1)
    ok("an emoji goes into the app", got() == "🍕", (got(), paste())); ok("the popup closed", not emoji()["open"]); time.sleep(.8)
    paste("text", "A"); time.sleep(.25); paste("text", "B"); time.sleep(2.5); ok("two close together both go in", got() == "🍕AB", got())
    mouse("h 29 w 30 k 47 w 30 r 29 w 400"); ok("what was copied is still there", got() == "🍕ABmine", got())
    put("emojiStay", True); call("slosh", "emoji"); time.sleep(1); typed("pizza"); key(ENTER); time.sleep(1.6); ok("staying open, it pastes too", got() == "🍕ABmine🍕", (got(), paste()))
    ok("and is still open", emoji()["open"]); key(ENTER, wait=60); key(ENTER, wait=60); time.sleep(2.5); ok("two quick picks both go in", got() == "🍕ABmine🍕🍕🍕", got())
    key(ESC); ok("Escape closes it", not emoji()["open"]); time.sleep(.6); mouse("h 29 w 30 k 47 w 30 r 29 w 400"); ok("and the clipboard is as before", got().endswith("mine"), got())
    ok("only what was copied is in the history", names() == ["mine"], names())

if PART == "slow":      # Apps that are not ready for keys when they come back to the front
    META = 125; real = lambda k: mouse(f"h {META} w 40 k {k} w 60 r {META} w 1400")
    pad("Deafish"); copy("text", "mine"); real(52); typed("pizza"); key(ENTER); time.sleep(2); ok("one that misses the first press gets another", got("Deafish") == "🍕", (got("Deafish"), paste())); time.sleep(.5)
    pads["Deafish"].kill(); time.sleep(.6); pad("Deaf"); real(52); typed("pizza"); key(ENTER); time.sleep(4.5); ok("one that takes nothing", got("Deaf") == "" and paste()["last"] == "copied", (got("Deaf"), paste())); pads["Deaf"].kill(); time.sleep(.5)
    pad("After"); mouse("h 29 w 30 k 47 w 30 r 29 w 500"); ok("leaves it on the clipboard", got("After") == "🍕", got("After")); time.sleep(.3)
    real(47); key(ENTER); time.sleep(1); ok("Super+V pastes too", len(got("After")) == 2, got("After")); real(47); key(ENTER); time.sleep(1); ok("twice in a row", len(got("After")) == 3, got("After"))
    blob = lambda: [round(x) for x in json.loads(call("probe", "blob"))]; put("blobHome", "focused app", 1.2); b = blob()
    real(52); c = blob(); ok("the bar's blob stays where it is", st()["sheet"] == "emoji" and c == b and b[1] > b[0], (b, c)); shot("c-blob"); mouse("h 29 w 30 k 46 w 30 r 29 w 500"); ok("Ctrl+C copies and closes", st()["sheet"] == ""); n = got("After"); mouse("h 29 w 30 k 47 w 30 r 29 w 500"); ok("and it is on the clipboard", len(got("After")) == len(n) + 1 and got("After")[-1] == "🍕", got("After"))
    ok("the log says how it went, not what", "taken" in open(S + "/mouse.txt").read() and "🍕" not in open(S + "/mouse.txt").read(), "")

if PART == "apps":
    w.kill()        # It would share a button with the Qt app
    subprocess.run([B + "/slosh-clip", "say", "into the app"], env=env); time.sleep(.4)
    k = subprocess.Popen(["kitty", "--config", "NONE", "sh", "-c", f"cat > {S}/tty.txt"], env=env, stderr=subprocess.DEVNULL); time.sleep(3); popup(); key(ENTER, wait=900); key(ENTER); print("    ", paste()); ok("kitty", open(S + "/tty.txt").read().strip() == "into the app", open(S + "/tty.txt").read()); shot("c-kitty"); k.kill(); time.sleep(.5)
    k = subprocess.Popen(["konsole", "-e", "sh", "-c", f"cat > {S}/tty2.txt"], env=env, stderr=subprocess.DEVNULL); time.sleep(3); popup(); key(ENTER, wait=900); key(ENTER); ok("Konsole", os.path.exists(S + "/tty2.txt") and open(S + "/tty2.txt").read().strip() == "into the app", paste()); k.kill(); time.sleep(.5)
    open(S + "/qt.qml", "w").write('import QtQuick\nWindow { visible: true; width: 400; height: 200; title: "Qt:" + t.text; TextEdit { id: t; anchors.fill: parent; focus: true } }')
    k = subprocess.Popen(["qml6", S + "/qt.qml"], env=dict(env, QT_QPA_PLATFORM="wayland")); time.sleep(2); popup(); key(ENTER, wait=900); ok("a Qt app", call("probe", "task", "Qt:into the app") != "null", (paste(), call("probe", "task", "Qt"))); shot("c-qt"); k.kill(); time.sleep(.4)
    os.mkdir(S + "/ff"); open(S + "/ff/user.js", "w").write('user_pref("browser.shell.checkDefaultBrowser", false); user_pref("browser.aboutwelcome.enabled", false); user_pref("datareporting.policy.dataSubmissionEnabled", false); user_pref("termsofuse.bypassNotification", true); user_pref("browser.startup.homepage_override.mstone", "ignore"); user_pref("network.manage-offline-status", false);\n')
    open(S + "/p.html", "w").write("<title>FF:</title><textarea autofocus oninput='document.title=\"FF:\"+this.value'></textarea>")
    k = subprocess.Popen(["firefox", "--no-remote", "--profile", S + "/ff", "file://" + S + "/p.html"], env=dict(env, MOZ_ENABLE_WAYLAND="1", HOME=S), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); t = time.time()
    while call("probe", "task", "FF:") == "null" and time.time() - t < 25: time.sleep(.5)
    time.sleep(2.5); popup(); key(ENTER, wait=1000); shot("c-firefox"); ok("Firefox", call("probe", "task", "FF:into the app") != "null", (paste(), call("probe", "task", "FF"))); k.terminate()

if PART == "x11":
    print("     DISPLAY", os.environ.get("DISPLAY")); pad(GDK_BACKEND="x11"); copy("text", "copied in X11", 1); ok("an X11 app's copies are kept", names()[:1] == ["copied in X11"], clips())
    subprocess.run([B + "/slosh-clip", "say", "into X11"], env=env); time.sleep(.6); popup(); key(ENTER, wait=1200); ok("and it is pasted into", got() == "into X11", (got(), paste())); paste("text", "🙂"); time.sleep(1.6); ok("words too", got() == "into X11🙂", got())

if PART == "still":
    T = os.sysconf("SC_CLK_TCK"); pid = clips()["pid"]
    def used(p): f = open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split(); n = sum(int(l.split()[1]) for l in open(f"/proc/{p}/status") if "ctxt" in l); return (int(f[11]) + int(f[12])) / T, n
    put("statPins", "", 2); a, b = used(pid), used(q.pid); time.sleep(8); c, d = used(pid), used(q.pid)
    ok("waiting costs nothing", c[1] - a[1] <= 1 and d[0] - b[0] < .08, (a, c, b, d)); m = [int(l.split()[1]) for l in open(f"/proc/{pid}/smaps_rollup") if l.startswith("Pss:")][0]; ok(f"the watcher is small: {m} kB", m < 2500, m)
    pss = lambda: int(next(l for l in open(f"/proc/{q.pid}/smaps_rollup") if l.startswith("Pss:")).split()[1]) // 1024
    popup(); call("slosh", "close"); time.sleep(1.5); m = pss(); [(popup(), call("slosh", "close"), time.sleep(.2)) for _ in range(12)]; time.sleep(1.5); ok("opening it often leaves nothing behind", pss() - m < 12, (m, pss())); a = used(q.pid); time.sleep(4); b = used(q.pid); ok("and it is still again after", b[1] - a[1] < 200 and b[0] - a[0] < .06, (a, b))
    if pid: os.kill(pid, 9); time.sleep(3.2); s = clips(); ok("a watcher that dies comes back", s["watching"] and s["pid"] != pid, s)
    # Plasma's own service, when its panel is there
    fake = subprocess.Popen([sys.executable, "-c", 'from gi.repository import Gio,GLib\nx="<node><interface name=\'org.kde.klipper.klipper\'><method name=\'getClipboardHistoryMenu\'><arg type=\'as\' direction=\'out\'/></method><method name=\'setClipboardContents\'><arg type=\'s\' direction=\'in\'/></method></interface></node>"\ndef f(b,s,p,i,m,a,r):\n print(m,*a.unpack(),flush=True); r.return_value(GLib.Variant("(as)",(["plasma one","plasma two"],)) if m[0]=="g" else None)\nb=Gio.bus_get_sync(2); b.register_object("/klipper",Gio.DBusNodeInfo.new_for_xml(x).interfaces[0],f,None,None); Gio.bus_own_name_on_connection(b,"org.kde.klipper",0,None,None); GLib.MainLoop().run()'], stdout=open(S + "/fake.txt", "w")); time.sleep(1)
    popup(); time.sleep(.4); s = clips(); ok("Plasma's history is used while it runs, and only that", s["plasma"] and not s["watching"] and [f[1] for f in part()["found"]] == ["plasma one", "plasma two"], (s, part())); key(DOWN, ENTER, wait=700); ok("and told what you picked", "setClipboardContents plasma two" in open(S + "/fake.txt").read(), open(S + "/fake.txt").read()); fake.kill(); time.sleep(.4); popup(); time.sleep(.6); ok("ours takes over when it goes", clips()["watching"] and not clips()["plasma"], clips()); key(ESC)

bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for l in open(S + "/mouse.txt") if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|pixmap|Could not load icon", l, re.I)}); ok("no warnings", not bad, bad[:8])
for p in pads.values(): p.kill()
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
