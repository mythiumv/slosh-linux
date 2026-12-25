"""The emoji popup. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/emoji.py [use|tones|settings|memory]"
"""
import os, re
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
PART = sys.argv[1] if len(sys.argv) > 1 else ""; SHOT = os.environ.get("SHOTS")
def shot(n):
    if SHOT: subprocess.run(["spectacle", "-b", "-n", "-f", "-o", f"{SHOT}/{n}.png"], capture_output=True)
def put(k, v, wait=.4): call("slosh", "set", k, json.dumps(v)); time.sleep(wait)
def look(): return json.loads(call("probe", "part", "emoji"))
META, SHIFT, CTRL, TAB, ENTER, ESC, LEFT, RIGHT, UP, DOWN, END, HOME, DEL, BACK = 125, 42, 29, 15, 28, 1, 105, 106, 103, 108, 107, 102, 111, 14
def keys(*k, wait=250): mouse(" ".join(f"k {c} w 25" for c in k) + f" w {wait}")
ROWS = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]; CODE = {c: b + i for b, r in zip((16, 30, 44), ROWS) for i, c in enumerate(r)}; CODE[" "] = 57
def typed(t, wait=350): keys(*[CODE[c] for c in t], wait=wait)
def chord(*c, wait=700): mouse(" ".join(f"h {k} w 30" for k in c[:-1]) + f" k {c[-1]} w 30 " + " ".join(f"r {k}" for k in reversed(c[:-1])) + f" w {wait}")
def pop(): chord(META, 52)
def clear(n): keys(*[BACK] * n)
def click(x, y, b=272, wait=400): mouse(f"m {x} {y} w 80 d {b} w 40 u {b} w {wait}")
def pss(): return int(next(l for l in open(f"/proc/{q.pid}/smaps_rollup") if l.startswith("Pss:")).split()[1]) / 1024
def opened():
    for _ in range(30):
        if (l := look())["loaded"] and l["found"] or l["group"] == "Recent": return l
        time.sleep(.05)
    return l
time.sleep(1)
if PART in ("", "use"):
    t = time.time(); pop(); l = opened(); ok("Super+. opens it", l["open"] and st()["sheet"] == "emoji", l); ok("with everything Plasma knows", l["loaded"] > 1800, l["loaded"]); shot("e-open")
    ok("first on smileys, none used yet", l["group"] == "Smileys" and l["now"] == "😀", l)
    keys(RIGHT, RIGHT, DOWN); l = look(); ok("arrows walk through the grid", l["index"] == 11, l["index"]); keys(LEFT, UP); ok("both ways", look()["index"] == 1, look()["index"]); keys(LEFT, LEFT, LEFT, UP); ok("and stop at the start", look()["index"] == 0, look()["index"])
    keys(END); l = look(); ok("End goes to the last", l["index"] == l["found"] - 1, l["index"]); shot("e-end"); keys(DOWN, RIGHT); ok("and stops there", look()["index"] == l["index"]); keys(HOME)
    seen = []
    for _ in range(10): seen.append(look()["group"]); keys(TAB)
    ok("Tab goes round the groups", len(set(seen)) == 10 and look()["group"] == "Smileys", seen); chord(SHIFT, TAB, wait=300); ok("Shift+Tab the other way", look()["group"] == "Recent", look()["group"]); keys(TAB)
    l = look(); click(l["spot"][2] + l["spot"][4] * 4.5, l["spot"][3]); l = look(); ok("a click opens a group", l["group"] == "Food and drink" and l["now"] == "🍇", l); shot("e-food")
    typed("pizza"); l = look(); ok("search by name", l["now"] == "🍕", l["first"][:5]); shot("e-search"); clear(5); typed("lol"); l = look(); ok("by keyword", "🤣" in l["first"] and l["now"] in l["first"], l["first"][:9]); clear(3)
    typed("cat heart"); l = look(); ok("by several words", l["now"] == "😻", l["first"][:5]); clear(9); typed("germany"); ok("flags too", look()["now"] == "🇩🇪", look()["first"][:5]); clear(7)
    typed("qqqq"); l = look(); ok("nothing found is no trouble", l["found"] == 0 and l["now"] == "", l); shot("e-none"); keys(ENTER); ok("Enter then does nothing", look()["open"] and not look()["given"]); clear(4)
    typed("pizza"); keys(ENTER, wait=600); l = look(); ok("Enter hands it over and closes", l["given"] == ["🍕"] and not l["open"], l["given"])
    pop(); opened(); l = look(); ok("what was used comes first", l["group"] == "Recent" and l["now"] == "🍕" and l["query"] == "", l); keys(TAB, RIGHT); l = look(); click(*l["spot"][:2], wait=600); l = look(); ok("a click hands over too", l["given"] == ["🍕", "😃"] and not l["open"], l["given"])
    pop(); opened(); l = look(); ok("the last one first", l["first"][:3] == ["😃", "🍕", "😀"], l["first"][:4]); shot("e-recent"); keys(RIGHT, RIGHT, DOWN); ok("and the arrows lead on from there", look()["index"] == 2 + 9, look()["index"]); keys(DEL); ok("only recent ones can be forgotten", len(look()["recent"]) == 2); keys(HOME); keys(DEL); ok("Delete forgets one", look()["recent"] == ["🍕"] and look()["now"] == "🍕", look()["recent"]); keys(ESC, wait=500); ok("Escape closes", not look()["open"] and len(look()["given"]) == 2)
    pop(); pop(); ok("Super+. closes it again", not look()["open"])
    for _ in range(6): mouse(f"h {META} k 52 r {META} w 60")
    time.sleep(.8); ok("many presses at once leave it whole", not look()["open"])
    q.terminate(); q.wait(); q = subprocess.Popen(["qs", "-p", D], env=env, stdout=open(S + "/mouse2.txt", "w"), stderr=subprocess.STDOUT); time.sleep(3.5); pop(); opened(); l = look(); ok("remembered after a restart", l["first"][:2] == ["🍕", "😀"] and l["index"] == 0 and l["now"] == "🍕" and l["group"] == "Recent", l)
if PART in ("", "tones"):
    pop(); opened(); typed("waving hand"); l = look(); ok("plain without a tone", l["now"] == "👋", l["first"][:4]); chord(CTRL, 20, wait=300); l = look(); ok("Ctrl+T shows its tones", l["tones"] == 5 and l["tone"] == "👋", l); shot("e-tones"); keys(RIGHT, RIGHT); keys(ENTER, wait=600); l = look(); ok("a tone is handed over", l["given"] == ["👋🏼"] and not l["open"], l["given"])
    pop(); opened(); typed("waving hand"); ok("and stays with that one", look()["now"] == "👋🏼"); clear(11); typed("thumbs up"); ok("but not the others", look()["now"] == "👍", look()["now"]); clear(9)
    put("emojiTone", "dark"); typed("thumbs up"); ok("the setting changes all", look()["now"] == "👍🏿", look()["now"]); clear(9); typed("waving hand"); ok("that one too", look()["now"] == "👋🏿", look()["now"]); clear(11)
    typed("woman astronaut"); ok("joined ones keep together", look()["now"] == "👩🏿‍🚀", look()["now"]); clear(15)
    typed("man and woman holding"); l = look(); ok("two people in one tone", l["now"] in ("👫🏿", "👫"), l["now"]); chord(CTRL, 20, wait=300); l = look(); ok("and every pair of tones", l["tones"] == 25, l["tones"]); shot("e-pair"); keys(UP); ok("arrows inside", look()["tone"] != l["tone"], l["tone"]); keys(ESC, wait=300); l = look(); ok("Escape leaves only the tones", l["open"] and l["tones"] == -1, l)
    clear(21); typed("thumbs up"); l = look(); click(*l["spot"][:2], 273); ok("right click shows them", look()["tones"] == 5); click(l["spot"][0], l["spot"][1] - 400 if l["spot"][1] > 700 else 300, wait=300); clear(9)
    put("emojiTone", "none")
if PART in ("", "settings"):
    pop(); opened(); a = look(); put("emojiColumns", 14, .6); put("emojiRows", 3, .6); b = look(); ok("columns and rows", b["wide"] == 14 * 42 + 24 and b["tall"] == 3 * 42 + 136 and a["tall"] > b["tall"], (a["wide"], b["wide"], b["tall"])); keys(DOWN); ok("arrows follow", look()["index"] == 14, look()["index"]); put("emojiSize", 50, .6); shot("e-big"); put("emojiColumns", 5); put("emojiSize", 18, .6); shot("e-small"); ok("size", look()["tall"] == 3 * 27 + 136, look()["tall"])
    put("emojiColumns", 9); put("emojiRows", 6); put("emojiSize", 28); put("edge", "left", 1.5); call("slosh", "close"); time.sleep(.5); pop(); l = opened(); ok("with the bar on the left", l["open"] and l["loaded"] > 1800); shot("e-left"); call("slosh", "close"); put("edge", "bottom", 1.5)
    # Staying open: the app must have the keyboard while it is handed over, and the popup after that
    open(S + "/keys.qml", "w").write('import QtQuick\nWindow { visible: true; width: 500; height: 300; title: "Keys"; onActiveChanged: console.log("active", active); Item { focus: true; anchors.fill: parent; Keys.onPressed: e => console.log("key", e.key) } }')
    app = subprocess.Popen(["qml6", S + "/keys.qml"], stdout=open(S + "/keys.txt", "w"), stderr=subprocess.STDOUT); time.sleep(2); put("emojiStay", True)
    def told(): return re.findall(r"(active \w+|key \d+)", open(S + "/keys.txt").read())
    pop(); opened(); n = len(told()); typed("pizza"); mouse(f"k {ENTER} w 340"); l = look(); mouse("k 30 w 60"); had = told()[n:]; time.sleep(.8); l2 = look()
    ok("staying open lets go of the keyboard for the paste", l["taking"] and l["open"] and "key 65" in had, (had, l["taking"])); ok("and takes it back", l2["open"] and not l2["taking"] and l2["given"][-1] == "🍕", l2)
    clear(5); typed("grapes"); ok("to go on typing", look()["now"] == "🍇", look()["query"]); mouse(f"k {ENTER} w 20 k {ENTER} w 1400"); l = look(); ok("quick picks all arrive", "".join(l["given"]).endswith("🍇"), l["given"]); keys(ESC, wait=500); ok("Escape still closes", not look()["open"]); put("emojiStay", False)
    put("emojiRecent", 0); pop(); opened(); ok("no recent ones when set to 0", look()["group"] == "Smileys", look()["group"]); call("slosh", "close"); app.kill()
if PART in ("", "memory"):
    time.sleep(1); before = pss(); t = time.time(); call("slosh", "emoji"); opened(); took = time.time() - t; time.sleep(.8); first = pss()
    for g in range(9): keys(TAB, wait=60); [mouse(f"k {109} w 40") for _ in range(12)]
    full = pss(); cpu = sum(map(int, open(f"/proc/{q.pid}/stat").read().rsplit(")", 1)[1].split()[11:13])); time.sleep(3); still = sum(map(int, open(f"/proc/{q.pid}/stat").read().rsplit(")", 1)[1].split()[11:13])) - cpu
    call("slosh", "close"); time.sleep(1); ok("kept for a moment", look()["kept"]); time.sleep(6); l = look(); after = pss()
    print(f"     {took:.2f} s to open, before {before:.0f} MB, open {first:.0f}, all groups scrolled {full:.0f}, let go {after:.0f}; {still / 3:.1f} % cpu while open and still", flush=True)
    ok("lets go of it later", not l["kept"] and l["loaded"] == 0, l); ok("quick to open", took < 1, took); t = time.time(); pop(); ok("and it comes back", opened()["loaded"] > 1800)
bad = sorted({re.sub(r"\x1b\[[0-9;]*m", "", l).strip() for f in ("/mouse.txt", "/mouse2.txt") if os.path.exists(S + f) for l in open(S + f) if ("WARN" in l or "ERROR" in l) and not re.search("built against|portal|pipewire|org.bluez|pixmap|Could not load icon", l, re.I)}); ok("no warnings", not bad, bad[:8])
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
