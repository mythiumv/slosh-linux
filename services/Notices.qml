pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core

// Desktop notifications. Only takes over when nothing else shows them, which
// on Plasma means when its panel is gone.
Singleton {
    id: root
    property var shown: []      // On screen by themselves, newest first
    property var history: []    // What the calendar lists, newest first. Only in memory, never on disk.
    property double seen: 0
    property var stuck: null    // KWin asking what to do with apps that did not close. The power panel shows it.
    readonly property bool unread: history.some(e => e.at > seen)
    readonly property bool listing: Ui.sheet === "calendar"
    onListingChanged: {
        seen = Date.now();
        if (listing) for (const n of shown.slice()) if (n.transient) n.expire(); else drop(n);
    }
    // Not an inline component: an update that adds one to a singleton fails to load into a running Slosh
    Component {
        id: entry
        QtObject {
            property var n              // Null once the app was told it is over
            property var last: null     // What it said then
            property double at: 0
            property string key: ""
            readonly property var now: last ?? n
        }
    }

    function drop(n) { shown = shown.filter(x => x !== n); }
    // Its time on screen is over. It stays open for its app, so its buttons keep working in the list, unless the app set a time.
    function rest(n) { if (n.transient || n.expireTimeout > 0) n.expire(); else drop(n); }
    function forget(e) { history = history.filter(x => x !== e); e.destroy(1000); }
    function remove(e) { if (e.n) e.n.dismiss(); else forget(e); }
    function clear() { for (const e of history.slice()) remove(e); }
    function add(n) {
        const old = history.find(e => e.n === n), e = old ?? entry.createObject(root, { n: n, key: n.desktopEntry || n.appName || "Other" });
        e.at = Date.now();
        history = [e].concat(history.filter(x => x !== e));
        for (const x of history.slice(100)) remove(x);
        if (listing) seen = e.at;
    }
    function closed(n, reason) {
        drop(n);
        const e = history.find(e => e.n === n);
        if (!e) return;
        if (reason !== NotificationCloseReason.Expired) { forget(e); return; }
        // Pictures sent along are gone with it, icons and files are not
        e.last = { appName: n.appName, summary: n.summary, body: n.body, appIcon: n.appIcon, desktopEntry: n.desktopEntry, urgency: n.urgency, actions: [], hints: { "sender-pid": n.hints["sender-pid"] }, image: /^(image:\/\/icon\/|file:|\/)/.test(n.image) ? n.image : "" };
        e.n = null;
    }

    // A click on one takes you to its app. False when there is nothing to go to.
    function visit(n) {
        const action = Array.from(n.actions ?? []).find(a => a.identifier === "default"), own = n.appName === "Slosh";
        const app = own ? null : DesktopEntries.byId(n.desktopEntry ?? "") ?? DesktopEntries.heuristicLookup(n.desktopEntry || n.appName || "");
        const names = [n.desktopEntry, n.appName, app?.id, app?.startupClass], pid = n.hints?.["sender-pid"] ?? 0;
        if (action) {
            const was = Fullscreen.current();
            action.invoke();
            // Most apps cannot come to the front by themselves on Wayland. One that opened something else is left alone.
            if (!own) late.createObject(root, { then: () => { const now = Fullscreen.current(); if (!was || !now || now === was) Fullscreen.raise(names, pid); } });
            return true;
        }
        if (own) return false;
        if (Fullscreen.raise(names, pid)) return true;
        if (!app || app.noDisplay) return false;
        Launch.open(app);
        return true;
    }
    Component { id: late; Timer { property var then; interval: 400; running: true; onTriggered: { then(); destroy(); } } }

    // Slosh's own. `done` gets the button that was clicked.
    function tell(args, done) { teller.createObject(root, { command: ["notify-send", "-a", "Slosh"].concat(args), done: done ?? null }).running = true; }
    Component {
        id: teller
        Process {
            property var done
            stdout: StdioCollector { onStreamFinished: { const t = text.trim(); if (t && done) done(t); } }
            onExited: destroy(1000)
        }
    }

    // What came in while a game or film had the screen
    property int missed: 0
    readonly property bool playing: Config.v.noticeGame && Fullscreen.on
    onPlayingChanged: if (playing) after.stop(); else if (missed) after.restart()
    Timer {
        id: after
        interval: 1200      // Not when a game only changes its window
        onTriggered: {
            const n = Math.min(root.missed, root.history.length);
            root.missed = 0;
            if (n && !root.listing) root.tell(["-e", "-i", "notifications", "-A", "default=Show", n + (n === 1 ? " notification" : " notifications") + " while you were in fullscreen", "Click to see " + (n === 1 ? "it" : "them")], () => { if (!root.listing) Ui.toggle("calendar", null, 0); });
        }
    }

    // Icon names can arrive as a picture; treat them as icons again
    function named(n) { const s = n?.image ?? ""; return s.startsWith("image://icon/") ? decodeURIComponent(s.slice(13)).replace(/\?.*$/, "") : ""; }
    function photo(n) { return named(n) ? "" : n?.image ?? ""; }
    function icon(n) { return n?.appIcon || DesktopEntries.byId(n?.desktopEntry ?? "")?.icon || "preferences-desktop-notification-bell"; }
    function plain(t) {     // Some apps send markup without asking
        return String(t ?? "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]{0,500}>/g, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").slice(0, 1000);
    }

    LazyLoader {
        active: Config.v.notices
        onActiveChanged: if (!active) { root.shown = []; for (const e of root.history.slice()) root.forget(e); }
        NotificationServer {
            bodySupported: true
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true
            onNotification: n => {
                if (n.hints["x-kde-eventId"] === "cancellogout") {
                    n.tracked = true;
                    n.closed.connect(() => { if (root.stuck === n) root.stuck = null; });
                    root.stuck = n;
                    return;
                }
                const urgent = n.urgency === NotificationUrgency.Critical;
                // Left from before Slosh reloaded, silenced, or right there in the open list
                const quiet = n.lastGeneration || (Config.v.noticeQuiet || root.playing) && !urgent || root.listing;
                if (quiet && n.transient) return;
                n.tracked = true;
                n.closed.connect(reason => root.closed(n, reason));
                if (!n.transient) root.add(n);
                if (n.lastGeneration) root.seen = Date.now();
                if (quiet) { if (root.playing && !Config.v.noticeQuiet && !n.lastGeneration && !n.transient) root.missed++; return; }
                // An app may update one that is still on screen
                root.shown = [n].concat(root.shown.filter(x => x !== n && x.id !== n.id));
                for (const old of root.shown.slice(Config.v.noticeMax)) root.rest(old);
            }
        }
    }
}
