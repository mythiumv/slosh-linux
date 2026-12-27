pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/walls.js" as W

// Finds wallpapers online, keeps the ones you use and sets them. Your search words go to the
// site you picked, and nowhere else.
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    // Tests have a site of their own, or none; "web" is the real ones
    readonly property string base: { const b = Quickshell.env("SLOSH_WALLS"); return b === "web" ? "" : b || (Quickshell.env("SLOSH_TEST") === "1" ? "http://127.0.0.1:9" : ""); }
    readonly property string dir: (Config.v.wallDir || (Quickshell.env("SLOSH_CONFIG") ? Config.dir + "/wallpapers" : home + "/Pictures/Wallpapers")).replace(/^~(?=\/|$)/, home)
    readonly property string other: (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/wallpapers"
    function url(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }

    // The one on the desktop
    property string set: ""         // Until Plasma has written it down
    readonly property string current: set || (Tint.wallpaper ? decodeURIComponent(Tint.wallpaper.slice(7)) : "")
    Connections { target: Tint; function onWallpaperChanged() { root.set = ""; } }
    function apply(path) {
        problem = "";
        set = path;
        setter.queue = path;
        if (!setter.running) setter.go();
    }
    // One at a time, and of many quick clicks the last one counts
    Process {
        id: setter
        property string queue: ""
        function go() { command = ["plasma-apply-wallpaperimage", queue]; queue = ""; running = true; }
        onExited: code => { if (code) { root.problem = "Plasma did not take that wallpaper"; root.set = ""; } if (queue) go(); }
    }

    // Search
    property string site: "wallhaven"
    property string words: ""
    property var filters: Object.assign({}, W.start)
    property var found: []
    property int page: 0
    property bool more: false
    property string problem: ""
    readonly property bool busy: seeker.running || later.running
    function choose(name, value) { filters = Object.assign({}, filters, { [name]: value }); seek(); }
    onSiteChanged: seek()
    onWordsChanged: later.restart()
    Timer { id: later; interval: 500; onTriggered: root.seek() }
    function seek() { later.stop(); found = []; more = false; page = 0; next(); }
    function next() {
        problem = "";
        seeker.wanted = { site: site, words: words, filters: filters, page: page + 1 };
        if (seeker.running) seeker.running = false; else seeker.go();
    }
    Process {
        id: seeker
        property var wanted: null
        property var asked: null
        property string text: ""
        function go() {
            asked = wanted; wanted = null; text = "";
            command = ["curl", "-fsSL", "--max-time", "20", "--max-filesize", "8000000", "-A", "slosh", "--", W.address(asked.site, asked.words, asked.filters, asked.page, root.base)];
            running = true;
        }
        stdout: StdioCollector { onStreamFinished: seeker.text = text }
        onExited: code => {
            if (wanted) { go(); return; }
            const got = code ? null : W.read(asked.site, text, asked.words, asked.filters, asked.page);
            if (!got) { root.problem = code === 22 ? "The site is busy or refused. Try again in a minute." : "Nothing came back. Are you online?"; return; }
            const have = {};
            for (const p of root.found) have[p.id] = true;
            root.found = root.found.concat(got.list.filter(p => have[p.id] ? false : have[p.id] = true));
            root.page = asked.page;
            root.more = got.more;
            // Everything on this page was filtered out
            if (!got.list.length && got.more && asked.page < 5) root.next();
        }
    }

    // Get one and use it
    property string getting: ""
    function pathOf(picture) { return dir + "/" + W.fileName(site, picture); }
    function use(picture) {
        const path = pathOf(picture);
        problem = "";
        if (saved.includes(path)) { getter.wanted = null; getting = ""; if (getter.running) getter.running = false; apply(path); return; }
        getting = picture.id;
        getter.wanted = { url: picture.full, path: path };
        if (getter.running) getter.running = false; else getter.go();
    }
    Process {
        id: getter
        property var wanted: null
        property var asked: null
        function go() {
            asked = wanted; wanted = null;
            // Whole and really a picture before it gets its name
            command = ["sh", "-c", 'mkdir -p "${2%/*}" && t=$(mktemp "${2%/*}/.slosh-XXXXXX") || exit 9; trap \'rm -f "$t"\' EXIT; trap \'kill $! 2>/dev/null; wait; exit 8\' TERM INT
curl -fsSL --proto "$3" --max-time 180 --max-filesize 120000000 -A slosh -o "$t" -- "$1" & wait $! || exit 1
case $(file -b --mime-type "$t") in image/jpeg|image/png|image/webp) chmod 644 "$t" && mv -f "$t" "$2" ;; *) exit 2 ;; esac', "sh", asked.url, asked.path, root.base ? "=http,https" : "=https"];
            running = true;
        }
        onExited: code => {
            if (wanted) { go(); return; }
            if (!root.getting) return;
            root.getting = "";
            if (code) { root.problem = code === 9 ? "Could not write to " + root.dir : "That picture could not be loaded"; return; }
            root.saved = [asked.path].concat(root.saved);
            root.apply(asked.path);
        }
    }

    // The ones you have, newest first
    property var saved: []
    function relist() { lister.running = true; }
    onDirChanged: relist()
    Component.onCompleted: relist()
    Process {
        id: lister
        command: ["sh", "-c", 'find -L "$@" -maxdepth 1 -type f ! -name ".*" \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) -printf "%T@\\t%p\\n" 2>/dev/null | sort -rn | cut -f2-', "sh", root.dir, root.other]
        stdout: StdioCollector { onStreamFinished: { const all = [...new Set(text.split("\n").filter(p => p))]; if (JSON.stringify(all) !== JSON.stringify(root.saved)) root.saved = all; } }
    }
    function remove(path) { saved = saved.filter(p => p !== path); Quick.run(["gio", "trash", "--", path]); }

    // Accents
    function plain(colors) { return colors.map(c => ({ h: Math.max(c.hslHue, 0), s: c.hslSaturation, l: c.hslLightness })); }
    function accents(colors) { return W.accents(plain(colors), Qt.color(Config.v.pillColor).hslLightness < 0.5, 6); }
    // One you picked by hand colors fastfetch too, until the next wallpaper
    property var picked: ({})
    function accent(value) {
        Config.assign(value ? { accentSource: "fixed", accent: value } : { accentSource: "wallpaper" });
        picked = { paper: Tint.wallpaper, color: value };
    }

    // fastfetch: a logo cut from the wallpaper, and your settings for it in its color
    readonly property bool fetch: Config.v.wallFetch
    readonly property string folder: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/fastfetch"
    readonly property string wish: {
        if (!fetch) return "off";
        if (!Tint.wallpaper || !shades.colors.length) return "";
        return JSON.stringify([Tint.wallpaper, picked.paper === Tint.wallpaper && picked.color || W.accents(plain(shades.colors), true, 1)[0] || ""]);
    }
    onWishChanged: settle.restart()
    ColorQuantizer { id: shades; depth: 4; rescaleSize: 64; source: root.fetch ? Tint.wallpaper : "" }
    Timer { id: settle; interval: 500; onTriggered: root.match() }
    property var note: ({})         // { wish, before, written }: what the settings were, to put them back
    FileView {
        id: noteFile
        path: Config.dir + "/fastfetch.json"
        blockLoading: true; blockWrites: true; printErrors: false
        onLoaded: { try { root.note = JSON.parse(text()) ?? {}; } catch (e) { root.note = {}; } }
    }
    FileView { id: fetchFile; path: root.folder + "/config.jsonc"; blockWrites: true; preload: false; printErrors: false }
    function match() {
        if (!wish || (note.wish ?? "off") === wish) return;
        if (painter.running) { settle.restart(); return; }
        painter.wish = wish;
        painter.command = ["sh", "-c", 'if [ -n "$3" ]; then sh "$2" "$3" "$1/slosh.png" >&2; else rm -f -- "$1/slosh.png"; fi; mkdir -p "$1"; [ ! -e "$1/config.jsonc" ] || cat "$1/config.jsonc" || echo UNREADABLE', "sh",
            folder, Quickshell.shellPath("scripts/fetch-logo.sh"), wish === "off" ? "" : decodeURIComponent(JSON.parse(wish)[0].slice(7))];
        painter.running = true;
    }
    Process {
        id: painter
        property string wish
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.info("fastfetch logo: " + text.trim()) }
        // The logo can fail, such as on a distribution without one. The colors still follow.
        stdout: StdioCollector { onStreamFinished: root.recolor(painter.wish, text) }
    }
    function recolor(wish, text) {
        if (text.endsWith("UNREADABLE\n")) { problem = "fastfetch's settings could not be read"; return; }
        const now = text || null, ours = note.written !== undefined && now !== null;
        // What you changed in it since stays, only the color goes
        const before = ours ? W.untint(now, note.before, note.written) : now;
        if (wish === "off") {
            if (ours) { if (before === null) Quickshell.execDetached(["rm", "-f", "--", folder + "/config.jsonc"]); else fetchFile.setText(before); }
            note = { wish: "off" };
        } else {
            const c = JSON.parse(wish)[1], q = c ? Qt.color(c) : null, next = W.tint(before ?? W.plain, q && { h: Math.max(q.hslHue, 0), s: q.hslSaturation, l: q.hslLightness });
            note = { wish: wish, before: before, written: next };
        }
        // First what it was, then the change
        noteFile.setText(JSON.stringify(note, null, 1) + "\n");
        if (wish !== "off" && note.written !== now) fetchFile.setText(note.written);
        if (wish !== root.wish) settle.restart();
    }
    function look() { return { site: site, busy: busy, page: page, more: more, problem: problem, found: found, saved: saved, getting: getting, current: current, dir: dir, filters: filters, note: note, wish: wish }; }
    // For tests
    function act(what, value) {
        if (what === "site" || what === "words") root[what] = value;
        else if (what === "use") use(found[+value]);
        else if (what === "next") next();
        else if (what === "apply" || what === "accent") root[what](value);
        else if (what === "remove") remove(saved.find(p => p.endsWith("/" + value)));
        else choose(what, value);
    }
}
