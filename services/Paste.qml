pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.taskmanager as TM
import qs.core

// Puts things into the app you were in. Panels close first (Ui.sheet = ""), then call this.
Singleton {
    id: root
    readonly property string bin: Quickshell.env("SLOSH_BIN") || (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/slosh/bin"
    property bool built: false              // The two programs in paste/ are there
    property bool refused: false            // KWin does not let us press keys
    readonly property bool there: built && !refused     // Can press keys in other apps
    readonly property string problem: !built ? "Only copies: its helper is missing. Install gcc, then run install.sh again"
        : refused ? "Only copies: KWin does not let Slosh press keys. Log in again, or run install.sh again" : ""
    property var job: null                  // { words } while something is on its way
    property string last: ""                // How the last one went

    // Presses paste in the focused window, for what is on the clipboard already
    function press() { if (Config.v.autoPaste) begin({ words: null }); else last = "copied"; }
    // Pastes this text, then puts back what was on the clipboard before
    function text(words) {
        if (!words) return;
        if (Config.v.autoPaste && there) begin({ words: words });
        else { keep(words); last = "copied"; if (Config.v.autoPaste) failed(problem); }
    }
    function keep(words) { if (built) Quickshell.execDetached([bin + "/slosh-clip", "say", words]); else Quickshell.clipboardText = words; }
    function begin(what) {
        if (!there) { last = "copied"; failed(problem); return; }
        what.since = Date.now();
        what.app = "";
        job = what;
        last = "";
        focus.restart();
    }
    function failed(why) { Quickshell.execDetached(["notify-send", "-a", "Slosh", "-i", "edit-paste", "It is on your clipboard", why]); }
    function giveUp(why) {
        const words = job?.words;
        job = null;
        last = "copied";
        if (words) keep(words);
        failed(why);
    }

    // The panel has the keyboard until KWin has given it back to a window
    readonly property bool wanted: job !== null || Ui.sheet === "clipboard" || Ui.sheet === "emoji"
    onWantedChanged: if (wanted) check()
    LazyLoader { id: windows; active: root.wanted; TM.TasksModel { groupMode: TM.TasksModel.GroupDisabled; filterHidden: false } }
    function active() {
        const tm = windows.item, at = tm?.activeTask;
        return at?.valid ? String(tm.data(at, TM.AbstractTasksModel.AppId) || "window") : "";
    }
    Timer {
        id: focus
        interval: 20
        repeat: true
        onTriggered: {
            if (!root.job) { stop(); return; }
            // The emoji popup may stay open, and lets go of the keyboard itself
            const app = Ui.sheet === "" || (Ui.sheet === "emoji" && Config.v.emojiStay) ? root.active() : "";
            // The same one twice, so it is not caught in between
            if (app && app === root.job.app) { stop(); settle.restart(); return; }
            root.job.app = app;
            if (Date.now() - root.job.since > 1500) { stop(); root.giveUp("No window was waiting for it. Paste it with Ctrl+V"); }
        }
    }
    Timer {
        id: settle
        interval: Config.v.pasteDelay
        onTriggered: {
            if (!root.job) return;
            // Only now, so nothing but the app reads it
            if (root.job.words !== null) { lending.command = [root.bin + "/slosh-clip", "lend", root.job.words]; lending.running = true; }
            else root.chord();
        }
    }
    function chord() {
        const app = job.app.toLowerCase();
        const terminal = Config.v.pasteTerminals.toLowerCase().split(",").map(s => s.trim()).some(s => s && app.includes(s));
        pressing.command = [bin + "/slosh-paste"].concat(terminal ? ["shift"] : []);
        pressing.running = true;
    }
    Process { id: lending; onExited: code => { if (!root.job) return; if (code) root.giveUp("Paste it with Ctrl+V"); else root.chord(); } }
    Process {
        id: pressing
        onExited: code => {
            if (!root.job) return;
            if (code) { root.refused = true; root.giveUp("KWin does not let Slosh press keys yet"); return; }
            root.job = null;
            root.last = "pasted";
        }
    }

    function check() { if (!checking.running) checking.running = true; }
    Component.onCompleted: check()
    Process {
        id: checking
        command: ["sh", "-c", 'test -x "$1/slosh-clip" && test -x "$1/slosh-paste"', "sh", root.bin]
        onExited: code => { root.built = code === 0; if (code) root.refused = false; }
    }
    function act(what, value) {
        if (what === "text") text(value);
        else if (what === "press") press();
        return { there: there, problem: problem, last: last, busy: job !== null, app: active() };
    }
}
