pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Once a day, asks GitHub whether there is a newer Slosh, and pacman whether the system has updates.
// Only tells you. Installing happens in a terminal, where you see it (scripts/update.sh).
Singleton {
    id: root
    readonly property bool testing: Quickshell.env("SLOSH_TEST") === "1"
    readonly property string base: Quickshell.env("SLOSH_UPDATES") || (testing ? "" : "https://api.github.com/repos/mythiumv/slosh-linux")
    readonly property bool there: Config.v.updates !== "nothing"
    property string version: Quickshell.env("SLOSH_VERSION") || ""     // The commit this copy was installed from. Empty for one that was changed by hand.
    property var news: []           // What is new in Slosh
    property string newest: ""
    property int system: 0
    property bool busy: false
    property bool asked: false      // By you, so it answers in any case
    property string problem: ""
    FileView { path: Quickshell.shellPath("version"); printErrors: false; onLoaded: { const t = text().trim(); if (/^[0-9a-f]{40}$/.test(t)) root.version = t; } }
    // { checked, slosh, system }: when it last looked, the version and the day it last told you about
    FileView { id: file; path: Config.dir + "/updates.json"; printErrors: false; blockLoading: true; atomicWrites: true }
    function memory() { try { const m = JSON.parse(file.text()); return m && typeof m === "object" ? m : {}; } catch (e) { return {}; } }
    function remember(what) { file.setText(JSON.stringify(Object.assign(memory(), what)) + "\n"); }

    Timer { interval: root.testing ? 500 : 60000; running: root.there && root.base !== ""; onTriggered: root.daily() }
    Timer { interval: 3600000; repeat: true; running: root.there && root.base !== ""; onTriggered: root.daily() }
    function daily() { const at = memory().checked ?? 0, age = Date.now() - at; if (age > 86400000 || age < 0) check(false); }
    function check(mine) {
        if (mine) { asked = true; Notices.tell(["-e", "-i", "slosh", "Looking for updates"]); }
        if (busy) return;
        busy = true; problem = ""; news = []; newest = "";
        if (!version || !base) { packages(); return; }
        const r = new XMLHttpRequest();
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE) return;
            try {
                // 404: a version that was never published, so there is nothing to compare it with
                if (r.status !== 200 && r.status !== 404) throw new Error("status " + r.status);
                const a = r.status === 200 ? JSON.parse(r.responseText) : {};
                if (a.status === "ahead" && a.commits?.length) {
                    news = a.commits.map(c => String(c.commit.message).split("\n")[0].replace(/^Slosh for Linux: /, "").slice(0, 120)).reverse();
                    newest = String(a.commits[a.commits.length - 1].sha);
                }
            } catch (e) { problem = "GitHub did not answer"; }
            packages();
        };
        r.open("GET", base + "/compare/" + version + "...main");
        r.send();
    }
    function packages() {
        system = 0;
        if (Config.v.updates === "Slosh and system" && base) pacman.running = true; else finish();
    }
    // Compares with a list of its own, so nothing about the system changes
    Process { id: pacman; command: ["sh", "-c", "command -v checkupdates >/dev/null || exit 0; timeout 100 checkupdates --nocolor 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: { root.system = text.split("\n").filter(l => l.includes(" -> ")).length; root.finish(); } } }
    function finish() {
        busy = false;
        const m = memory(), day = 86400000, mine = asked, slosh = news.length > 0 && (mine || m.slosh !== newest), sys = system > 0 && (mine || Date.now() - (m.system ?? 0) > 3 * day);
        asked = false;
        // Without an answer it looks again in an hour
        const next = problem ? {} : { checked: Date.now() };
        if (slosh) next.slosh = newest;
        if (sys) next.system = Date.now();
        remember(next);
        if (!slosh && !sys) { if (mine) Notices.tell(["-e", "-i", "slosh", problem || (version ? "Everything is up to date" : "This Slosh was changed by hand, so it cannot be compared with the newest one")]); return; }
        const some = news.slice(0, 4).map(n => "• " + n).concat(news.length > 4 ? ["and " + (news.length - 4) + " more"] : []), packs = system + (system === 1 ? " system update" : " system updates");
        Notices.tell(["-i", "slosh"].concat(slosh ? ["-A", "slosh=Update Slosh"] : [], sys ? ["-A", "system=Update system"] : [],
            [slosh ? "Slosh has an update" : packs, slosh ? some.concat(sys ? ["", packs + " too"] : []).join("\n") : "Ready to install"]), what => install(what));
    }
    function install(what) { if (what === "slosh" || what === "system") Quick.run(["sh", Quickshell.shellPath("scripts/update.sh"), what]); }
    function act(what, value) { if (what === "install") install(value); }
    function look() { return { version: version, news: news, system: system, busy: busy, problem: problem, memory: memory() }; }
}
