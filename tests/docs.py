"""Every command the website tells people to use, tried for real. Only for a session of its own:
tests/nested.sh 1 "python3 $PWD/tests/docs.py"
"""
import os, re, shlex, tempfile
# An app that only leaves a mark when it is opened
app = tempfile.mkdtemp(prefix="slosh-docs-"); os.mkdir(app + "/applications")
open(app + "/applications/slosh-docs-test.desktop", "w").write(f"[Desktop Entry]\nType=Application\nName=Docs test\nExec=touch {app}/opened\n")
os.environ["XDG_DATA_DIRS"] = app + ":" + os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share")
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mouse.py")).read().split("pills=st()")[0])
SITE = D + "/docs/src/content/docs/"
read = lambda n: open(SITE + n).read()
get = lambda k: json.loads(call("slosh", "get", k))
window = lambda: json.loads(call("probe", "window") or "null")
def names(text): return re.findall(r"`([^`]+)`", text)
time.sleep(1)
commands = read("commands.md")
schema = open(D + "/core/schema.js").read()

# In the blocks: each line that starts with the call, without its comment
lines = [l for f in sorted(os.listdir(SITE)) if f.endswith((".md", ".mdx")) and f != "settings.md" for l in read(f).splitlines() if l.startswith("qs -c slosh ipc call slosh ") and "<" not in l]
lines += [l for l in open(D + "/README.md").read().splitlines() if l.startswith("qs -c slosh ipc call slosh ")]
call("probe", "profile", "save", "my profile"); time.sleep(.5)
for l in dict.fromkeys(lines):
    args = shlex.split(l, comments=True)[6:]
    r = subprocess.run(["qs", "-p", D, "ipc", "call", "slosh", *args], env=env, capture_output=True, text=True); out = r.stdout + r.stderr
    here = "Not here" in out and args[1] in ("brightness", "night")      # Nested KWin has no such screen
    bad = re.search(r"Not JSON|no such|Not here|not found|Too (few|many)|rror", out) and not here
    if args[0] == "set": bad = bad or get(args[1]) != json.loads(args[2])
    ok(" ".join(args) + ("  (not in this session)" if here else ""), not bad, out)
    if args[0] in ("quick", "launcher", "settings"): time.sleep(.4); call("slosh", "close")

# The table of what opens and closes
rows = re.findall(r"^\| `([^`]+)` \|", commands, re.M)
for c in rows:
    if c in ("close", "open firefox"): continue
    call("slosh", "close"); time.sleep(.3); out = call("slosh", *c.split()); time.sleep(.6); s = st()
    want = {"settings": lambda: window() is not None, "tasks": lambda: json.loads(call("probe", "part", "tasks") or "null") is not None, "page lab": lambda: call("probe", "page").strip() == "lab"}
    ok(c + " opens", want.get(c, lambda: s["sheet"] == c)(), (out, s["sheet"]))
call("slosh", "settings"); time.sleep(.6); call("slosh", "quick"); call("slosh", "close"); time.sleep(.6); ok("close closes", st()["sheet"] == "" and window() is None)

ok("open says so when there is no such app", call("slosh", "open", "not-there") == "No such app: not-there")
ok("open opens an app", call("slosh", "open", "slosh-docs-test") == "Docs test"); time.sleep(1.5); ok("which really starts", os.path.exists(app + "/opened"))
shown = subprocess.run(["qs", "-p", D, "ipc", "show"], env=env, capture_output=True, text=True).stdout; slosh = re.findall(r"function (\w+)\(", re.split(r"^target ", shown[shown.index("target slosh"):], flags=re.M)[1])
told = {c.split()[0] for c in rows} | {shlex.split(l)[6] for l in lines}; ok("ipc show lists them, and none is left out of the docs", slosh and set(slosh) == told, (slosh, told))

# The names a page lists are the ones there are
pages = names(re.search(r"The pages are (.*)", commands)[1])
ok("every page of the settings is listed", sorted(pages) == sorted(re.findall(r'\["(\w+)", "[^"]+"\]', re.search(r"const sections = \[(.*?)\];", schema, re.S)[1])), pages)
tiles = re.findall(r"^\|.*\| `(\w+)` \|$", read("quick-settings.md"), re.M)
real = re.findall(r"^            (\w+): \{ (?:slider: true, )?name:", open(D + "/services/Quick.qml").read(), re.M)
ok("every quick setting is listed", sorted(tiles) == sorted(real), (tiles, real))
for name, count in (("presets", 23),): ok(f"{count} {name}", len(re.findall(r'^    "[^"]+": \[', re.search(r"const presets = \{(.*?)\n\};", open(D + "/core/lab.js").read(), re.S)[1], re.M)) == count)
q.terminate(); w.kill(); rat.kill()
sys.exit(bool(failures))
