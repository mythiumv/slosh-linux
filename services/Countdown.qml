pragma Singleton
import QtQuick
import Quickshell
import qs.core

// The timer in the calendar. Goes by the clock, so it is right after sleep too.
Singleton {
    id: root
    readonly property bool on: kept.ends > 0 || kept.paused > 0
    readonly property bool resting: kept.paused > 0
    readonly property int left: resting ? kept.paused : Math.max(Math.ceil((kept.ends - now) / 1000), 0)
    property double now: Date.now()
    readonly property string text: {
        const h = Math.floor(left / 3600), two = n => String(n).padStart(2, "0");
        return (h ? h + ":" + two(Math.floor(left / 60) % 60) : Math.floor(left / 60)) + ":" + two(left % 60);
    }
    // Survives Slosh loading itself anew
    PersistentProperties { id: kept; reloadableId: "countdown"; property double ends: 0; property int paused: 0; property int of: 0 }
    function start(seconds) { now = Date.now(); kept.of = seconds; kept.paused = 0; kept.ends = now + seconds * 1000; }
    function stop() { kept.ends = 0; kept.paused = 0; }
    function pause() { if (resting) { now = Date.now(); kept.ends = now + kept.paused * 1000; kept.paused = 0; } else if (on) { const l = left; kept.paused = Math.max(l, 1); kept.ends = 0; } }
    Timer {
        interval: 200; repeat: true
        running: kept.ends > 0
        onTriggered: {
            root.now = Date.now();
            if (root.now < kept.ends) return;
            const of = kept.of;
            root.stop();
            Notices.tell(["-u", "critical", "-i", "chronometer", "Time is up", of >= 60 ? Math.round(of / 60) + (of < 90 ? " minute" : " minutes") : of + " seconds"]);
            if (Config.v.timerSound) Quick.run(["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]);
        }
    }
    function look() { return { on: on, resting: resting, left: left, text: text }; }
}
