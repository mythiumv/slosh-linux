"""Wallpapers: the sites, saving, the strip and fastfetch, with a site, a Plasma and a wallpaper of the test's own.
Only for a session of its own: tests/nested.sh 1 "python3 $PWD/tests/walls.py sites"    or strip
"""
import http.server, os, re, threading, urllib.parse
HERE = os.path.dirname(os.path.abspath(__file__)); X = os.environ["XDG_CONFIG_HOME"]; os.makedirs(X + "/fastfetch", exist_ok=True)
if "slosh-nested" not in X: raise SystemExit("Run this through nested.sh, or it changes your own wallpaper.")
T = os.environ["XDG_RUNTIME_DIR"] + "/walls"; os.makedirs(T + "/bin"); os.environ.update(HOME=T, XDG_DATA_HOME=T + "/share"); os.makedirs(T + "/share/wallpapers")
# The site: pictures w1 to w30, of which 3 is slow, 4 is a page and 5 is missing
asked = []
HUES = ["red", "orange", "green", "teal", "blue", "purple"]
def picture(n):
    f = f"{T}/p{n}.jpg"
    if not os.path.exists(f): os.system(f"ffmpeg -v error -y -f lavfi -i 'gradients=s=1920x1080:c0={HUES[n % 6]}:c1=black:x0=0:y0=0:x1=1900:y1=1000:d=1' -frames:v 1 {f}")
    return open(f, "rb").read()
for n in range(1, 13): picture(n)
os.system(f"cp {T}/p4.jpg '{T}/share/wallpapers/my 100% #1.jpg'; touch -d 2020-01-01 {T}/share/wallpapers/*")
class Site(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        u = urllib.parse.urlparse(self.path); q = {k: v[0] for k, v in urllib.parse.parse_qs(u.query).items()}; code, kind = 200, "application/json"
        if u.path.startswith("/pic/"):
            n = int(re.sub(r"\D", "", u.path)); kind = "image/jpeg"; full = "full" in u.path
            if full and n == 3: time.sleep(2.5)
            if full and n == 5: code, body = 404, b"no"
            else: body = b"<html>sorry</html>" if full and n == 4 else picture((n - 1) % 12 + 1)
        else:
            asked.append((u.path[1:], q)); page = int(q.get("page", 1)); at = f"http://127.0.0.1:{port}/pic"
            if q.get("q") == "slow": time.sleep(1.5)
            if q.get("q") == "broken": body = b"<html>busy</html>"
            elif q.get("q") == "busy": code, body = 429, b"{}"
            elif u.path == "/wallhaven":
                ids = [] if q.get("q") == "nothing" else range(24 * page - 23, 24 * page + 1)
                body = {"data": [{"id": f"w{n}", "resolution": "1920x1080", "dimension_x": 1920, "dimension_y": 1080, "path": f"{at}/full{n}.jpg", "thumbs": {"large": f"{at}/{n}.jpg"}} for n in ids], "meta": {"last_page": 2}}
            elif u.path == "/openverse": body = {"page_count": 1, "results": [{"id": "a/../b", "title": "Hill", "creator": "Me", "license": "by", "url": f"{at}/full2.jpg", "thumbnail": f"{at}/2.jpg", "width": 1920, "height": 1080}, {"id": "bad", "url": "file:///etc/passwd", "thumbnail": "x"}]}
            elif u.path == "/nasa": body = {"collection": {"items": [{"data": [{"nasa_id": f"N{w}", "title": "Sky"}], "links": [{"href": f"{at}/{w}.jpg", "width": 640, "height": 360}, {"href": f"{at}/full{w}.jpg", "width": w * 1000, "height": w * 600}]} for w in (1, 2)]}}
            else: body = {"images": [{"urlbase": "/th?id=OHR.Ice_EN-US1", "title": "Ice", "copyright": "Ice (© x)"}, {"urlbase": "/th?id=OHR.Sun_EN-US2", "title": "Sun", "copyright": "Sun (© y)"}]}
            if not isinstance(body, bytes): body = json.dumps(body).encode()
        self.send_response(code); self.send_header("Content-Type", kind); self.send_header("Content-Length", str(len(body))); self.end_headers()
        try: self.wfile.write(body)
        except BrokenPipeError: pass
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site); port = server.server_port
threading.Thread(target=server.serve_forever, daemon=True).start()
RC = X + "/plasma-org.kde.plasma.desktop-appletsrc"
def wallpaper(path): open(RC, "w").write(f"[Containments][1][Wallpaper][org.kde.image][General]\nImage=file://{path}\n")
wallpaper(f"{T}/p5.jpg")
def tool(name, text): open(f"{T}/bin/{name}", "w").write("#!/bin/sh\n" + text); os.chmod(f"{T}/bin/{name}", 0o755)
tool("plasma-apply-wallpaperimage", f'echo "$1" >> {T}/applied; [ ! -e {T}/refuse ] || exit 1; sleep .1; printf "[Containments][1][Wallpaper][org.kde.image][General]\\nImage=file://%s\\n" "$1" > {RC}\n')
os.environ.update(PATH=T + "/bin:" + os.environ["PATH"], SLOSH_WALLS=f"http://127.0.0.1:{port}")
MINE = '{ // mine\n  "logo": { "source": "arch_small" },\n  "display": { "color": { "keys": "38;2;189;189;189", "output": "38;2;250;20;20" } },\n  "modules": [ "os", { "type": "custom", "format": "{#48;2;58;58;58} x" } ]\n}\n'
FF = X + "/fastfetch/config.jsonc"; open(FF, "w").write(MINE)
exec(open(HERE + "/mouse.py").read().split("pills=st()")[0].replace("__file__", "HERE + '/x.py'"))
SHOT = os.environ.get("SHOTS"); DIR = S + "/cfg/wallpapers"
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def look(): return json.loads(call("probe", "part", "walls"))
def web(): return json.loads(call("probe", "part", "wallpapers"))
def do(what, value=""): call("probe", "act", "wallpapers", what, value)
def until(test, most=8):
    end = time.time() + most
    while time.time() < end:
        v = test()
        if v: return v
        time.sleep(.1)
def applied(): return open(T + "/applied").read().split("\n")[:-1] if os.path.exists(T + "/applied") else []
def has(n): return f"{DIR}/wallhaven-w{n}.jpg"
UP, DOWN, LEFT, RIGHT, ENTER, ESC, HOME, END = 103, 108, 105, 106, 28, 1, 102, 107

part = sys.argv[1] if len(sys.argv) > 1 else ""
if part != "strip":
    # The sites
    ok("nothing is asked before you look", asked == [], asked)
    call("slosh", "page", "walls"); until(lambda: web()["found"]); w = web(); ok("the page shows what is popular", len(w["found"]) == 24 and w["more"], len(w["found"]))
    ok("only safe pictures, as wide as a screen", asked[0][1]["purity"] == "100" and asked[0][1]["ratios"] == "16x9,16x10" and asked[0][1]["atleast"] == "1920x1080", asked[0]); time.sleep(1); shot("w-page")
    do("next"); ok("More brings the next page", until(lambda: len(web()["found"]) == 48) and not web()["more"])
    do("words", "a&b=c #ü"); until(lambda: asked[-1][1].get("q")); ok("words arrive as typed", asked[-1][1].get("q") == "a&b=c #ü", asked[-1])
    do("words", "slow"); time.sleep(.9); do("words", "quick"); time.sleep(2.2); ok("a slow answer does not replace a newer one", asked[-1][1]["q"] == "quick" and len(web()["found"]) == 24 and not web()["busy"], asked[-2:])
    do("size", "4k"); do("color", "0066cc"); do("shape", "portrait"); do("kind", "anime"); do("sort", "newest"); time.sleep(.6); sent = asked[-1][1]
    ok("filters are sent", (sent["atleast"], sent["colors"], sent["ratios"], sent["categories"], sent["sorting"]) == ("3840x2160", "0066cc", "portrait", "010", "date_added"), sent)
    do("words", "busy"); ok("a busy site says so", until(lambda: "busy" in web()["problem"])); do("words", "broken"); ok("so does one that answers nonsense", until(lambda: "Nothing came" in web()["problem"]))
    do("words", ""); do("shape", "wide"); do("size", "1080p"); do("site", "nasa"); until(lambda: web()["found"] and not web()["busy"]); ok("NASA: small ones are left out", [p["id"] for p in web()["found"]] == ["N2"], web()["found"])
    do("site", "openverse"); time.sleep(.8); ok("Openverse: only web addresses", [p["id"] for p in web()["found"]] == ["a/../b"], web()["found"])
    do("use", "0"); until(lambda: applied()); ok("a strange name stays in the folder", os.listdir(DIR) == ["openverse-a____b.jpg"], os.listdir(DIR))
    do("site", "bing"); time.sleep(.8); do("words", "ice"); time.sleep(1); ok("Bing is searched here", [p["name"] for p in web()["found"]] == ["Ice (© x)"], web()["found"]); do("words", "")

    # A click puts it on
    do("site", "wallhaven"); until(lambda: len(web()["found"]) == 24); n = len(applied())
    do("use", "0"); ok("a click sets it", until(lambda: applied()[n:] == [has(1)]), applied()); ok("and keeps it", until(lambda: web()["current"] == has(1) and has(1) in web()["saved"]) and os.path.getsize(has(1)) > 999)
    n = len(applied()); do("use", "2"); time.sleep(.3); do("use", "1"); time.sleep(3.5); ok("of two clicks the last one counts", applied()[n:] == [has(2)] and not os.path.exists(has(3)), applied()[n:])
    n = len(applied()); do("use", "3"); ok("a web page is not a wallpaper", until(lambda: web()["problem"]) and applied()[n:] == []); do("use", "4"); time.sleep(.8); ok("nor is a missing one", applied()[n:] == [] and web()["getting"] == "")
    ok("nothing half-loaded is left", sorted(os.listdir(DIR)) == ["openverse-a____b.jpg", "wallhaven-w1.jpg", "wallhaven-w2.jpg"], os.listdir(DIR))
    do("use", "0"); ok("one you have is not loaded again", until(lambda: applied()[n:] == [has(1)], 1))
    open(T + "/refuse", "w").close(); do("use", "1"); ok("Plasma saying no is told", until(lambda: "Plasma" in web()["problem"]) and web()["current"] == has(1), web()["current"]); os.remove(T + "/refuse")
    for i in range(5, 12): do("use", str(i)); until(lambda: has(i + 1) in web()["saved"])
    do("remove", "openverse-a____b.jpg"); time.sleep(.4); ok("Delete goes to the trash", json.loads(call("probe", "tiles"))["ran"][-1:] == [f"gio trash -- {DIR}/openverse-a____b.jpg"] and "openverse" not in str(web()["saved"])); call("slosh", "close")

if part == "strip":
    os.makedirs(DIR); names = [has(n) for n in (1, 2, 6, 7, 8, 9, 10, 11, 12)]
    for i, f in enumerate(names): os.system(f"cp {T}/p{i + 1}.jpg {f}; touch -d 2026-01-{i + 1:02} {f}")
    do("apply", has(12))
if part != "sites":
    # The strip
    until(lambda: web()["current"] == has(12)); mouse("h 125 w 40 h 42 w 40 k 17 w 40 r 42 w 40 r 125 w 1800"); l = look(); ok("the hotkey's strip opens on the one you have", st()["sheet"] == "wallpapers" and l["now"] == has(12) and l["count"] == 10, l)
    ok("with colors out of it", len([c for c in l["swatches"] if c.startswith("#")]) >= 2 and l["swatches"][0] == "auto", l["swatches"])
    mouse(f"k {RIGHT} w 150 k {RIGHT} w 600"); until(lambda: not look()["moving"], 3); l = look(); ok("arrows scroll", l["index"] == 2 and abs(l["at"] - 2) < .02 and not l["moving"], l); ok("without setting anything", web()["current"] == has(12)); shot("w-strip")
    mouse("s 15 w 900"); i = look()["index"]; ok("so does the wheel", i != 2, i)
    mouse(f"k {END} w 1200"); ok("End goes to the last", look()["index"] == 9); mouse(f"k {RIGHT} w 600"); ok("and no further", look()["index"] == 9 and look()["edges"][0] > 0); mouse(f"k {HOME} w 1200")
    l = look(); n = len(applied()); x = l["edges"][1] + 20; y = l["top"] + l["tall"] / 2; mouse(f"m {x} {y} w 200 d 272 w 60 u 272 w 1500"); l = look(); ok("a click on a slice sets it at once", l["index"] == 1 and applied()[n:] == [l["now"]] and st()["sheet"] == "wallpapers", (l, applied()[n:]))
    # Dragging
    mouse(f"k {HOME} w 1200"); do("apply", look()["now"]); until(lambda: web()["current"] == look()["now"]); time.sleep(.3); n = len(applied()); y = look()["top"] + look()["tall"] / 2; way = look()["stride"]
    def pull(px, steps=12, ms=25, x=1100): return f"m {x} {y} w 100 d 272 w 40 " + " ".join(f"m {x + px * i / steps:.0f} {y} w {ms}" for i in range(1, steps + 1))
    mouse(pull(-2 * way) + " w 500"); l = look(); shot("w-drag"); ok("the strip follows the pointer", l["dragging"] and abs(l["at"] - 2) < .12, l); ok("and sets nothing while held", applied()[n:] == [])
    mouse("u 272 w 1000"); until(lambda: not look()["moving"], 3); l = look(); ok("let go, the one it stops on is set, once", l["index"] == 2 and not l["moving"] and applied()[n:] == [l["now"]] and l["open"], (l, applied()[n:]))
    n = len(applied()); mouse(pull(-.3 * way) + " w 500 u 272 w 1200"); ok("a small drag goes back and sets nothing", look()["index"] == 2 and applied()[n:] == [], look())
    mouse(pull(-300, 4, 12) + " u 272 w 60"); shot("w-fling"); time.sleep(1.8); l = look(); ok("a fling goes further than the pointer", l["index"] > 3 and applied()[n:] == [l["now"]], (l, applied()[n:]))
    mouse(f"k {HOME} w 1200"); n = len(applied()); mouse(pull(500) + " w 400"); l = look(); ok("past the first it gives a little", -.6 < l["at"] < -.1, l); mouse(f"k {ESC} w 100 u 272 w 700"); ok("Esc while holding sets nothing", st()["sheet"] == "" and applied()[n:] == [], applied()[n:])
    call("slosh", "wallpapers"); time.sleep(.25); shot("w-open"); time.sleep(1.4); mouse(f"k {HOME} w 1200")
    l = look(); mouse(f"m {l['edges'][1] + 20} {y} w 200 d 272 w 60 u 272 w 1500"); l = look()
    # Diagonal: near the top a slice reaches further right than near the bottom
    top, low = l["edges"][1] + 40, l["top"] + 12; mouse(f"m {top} {low} w 200 d 272 w 60 u 272 w 900"); ok("slices really lean", look()["index"] == 1, look()["index"]); mouse(f"m {top} {l['top'] + l['tall'] - 12} w 200 d 272 w 60 u 272 w 1200"); ok("both ways", look()["index"] == 2, look()["index"]); l = look(); mouse(f"m {l['edges'][1]} {l['top'] + l['tall'] / 2} w 200 d 272 w 60 u 272 w 500"); ok("a divider closes nothing", look()["open"] and look()["index"] == 2)
    mouse(f"k {UP} w 200 k {LEFT} w 400"); l = look(); mouse(f"k {ENTER} w 600"); got = json.loads(call("slosh", "get", "accent")); ok("up to the colors, Enter picks one", l["above"] and got in l["swatches"] and got != "#ffffff" and json.loads(call("slosh", "get", "accentSource")) == "fixed", (got, l)); shot("w-accent")
    l = look(); mouse(f"m {l['colors'][0] + 34} {l['colors'][1] + 28} w 200 d 272 w 60 u 272 w 500"); ok("the first one follows the wallpaper", json.loads(call("slosh", "get", "accentSource")) == "wallpaper" and look()["chosen"] == 0)
    mouse(f"m {l['colors'][0] + 8 + 52 * (len(l['swatches']) - .5)} {l['colors'][1] + 28} w 200 d 272 w 60 u 272 w 600"); ok("the last one mixes your own", look()["mixing"]); shot("w-mix"); mouse(f"k {ESC} w 300 k {ESC} w 500"); ok("Esc closes that, then the strip", st()["sheet"] == "")
    call("slosh", "set", "animations", "false"); call("slosh", "wallpapers"); time.sleep(.8); mouse(f"k {RIGHT} w 200"); l = look(); ok("works without animations", l["at"] == l["index"] and not l["moving"], l)
    mouse(f"k {HOME} w 300"); n = len(applied()); mouse(pull(-way) + " w 500 u 272 w 600"); l = look(); ok("so does dragging", l["index"] == 1 and applied()[n:] == [l["now"]], (l, applied()[n:])); call("slosh", "close"); call("slosh", "set", "animations", "true")

    # fastfetch
    def ff(): return open(FF).read() if os.path.exists(FF) else None
    LOGO = X + "/fastfetch/slosh.png"
    ok("fastfetch is left alone at first", ff() == MINE and not os.path.exists(LOGO))
    call("slosh", "set", "wallFetch", "true"); ok("on, it gets a logo and a color", until(lambda: os.path.exists(LOGO) and ff() != MINE), ff()); one = ff()
    ok("only its grays change", "250;20;20" in one and "189;189;189" not in one and "58;58;58" not in one and "// mine" in one, one)
    size = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=width,height,pix_fmt", "-of", "csv=p=0", LOGO], capture_output=True, text=True).stdout.strip(); ok("the logo is see-through", size == "640,640,rgba", size)
    stamp = os.stat(LOGO).st_mtime_ns; do("apply", has(7)); ok("a new wallpaper changes both", until(lambda: os.stat(LOGO).st_mtime_ns != stamp and ff() != one), ff())
    two = ff(); do("accent", "#00ff00"); ok("an accent you pick counts too", until(lambda: ff() != two)); three = ff(); open(FF, "w").write(three.replace('"os"', '"os", "kernel"'))
    do("apply", has(8)); ok("your own later changes stay", until(lambda: '"kernel"' in ff() and ff() != three.replace('"os"', '"os", "kernel"')), ff())
    ok("fastfetch can read it", subprocess.run(["fastfetch", "-c", FF, "--pipe"], capture_output=True).returncode == 0)
    call("slosh", "set", "wallFetch", "false"); ok("off, all is as it was", until(lambda: ff() == MINE.replace('"os"', '"os", "kernel"') and not os.path.exists(LOGO)), ff())
    os.remove(FF); call("slosh", "set", "wallFetch", "true"); ok("without settings of yours, it writes some", until(lambda: ff() and "38;2;" in ff())); call("slosh", "set", "wallFetch", "false"); ok("and takes them away", until(lambda: ff() is None))
log = open(S + "/mouse.txt").read(); bad = [m for m in re.findall(r".*(?:TypeError|ReferenceError|Unable to assign|Binding loop|walls\.js).*", log)]; ok("no complaints", not bad, bad[:4])
q.terminate(); rat.kill()
sys.exit(failures > 0)
