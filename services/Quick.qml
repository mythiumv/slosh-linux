pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.core

// Everything the quick settings popup can hold
Singleton {
    id: root
    readonly property bool pretend: Quickshell.env("SLOSH_TEST") === "1"
    property var ran: []            // What tests would have done to the real system
    function run(args) { if (pretend) ran = ran.concat([args.join(" ")]); else Launch.run(args); }
    function lab() { Ui.sheet = ""; Ui.openSettings("lab"); }
    function page(name) { Ui.sheet = ""; run(["systemsettings", name]); }

    property bool awake: false      // The bar holds the screen on
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var link: Networking.devices.values.find(d => d.connected) ?? null
    readonly property var radio: Bluetooth.defaultAdapter
    readonly property var paired: radio ? radio.devices.values.filter(d => d.connected) : []

    // Brightness and night light are asked for while the popup is open

    property var screens: []
    property var night: ({ available: false, enabled: false, running: false })
    property real dim: -1           // Brightness being dragged, 0 to 1
    readonly property real brightness: dim >= 0 ? dim : screens.length ? screens[0].now / screens[0].max : 0
    readonly property bool watching: Ui.sheet === "quick"
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: root.watching; onTriggered: asking.running = true }
    Process {
        id: asking
        running: true
        command: ["python3", "-I", Quickshell.shellPath("scripts/quick.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    if (!holding.running) { root.screens = r.screens; root.dim = -1; }
                    if (!nightly.running) root.night = r.night;
                } catch (e) {}
            }
        }
    }
    // Monitors answer slowly, so it only sends the latest value now and then
    function setBrightness(part) { dim = Math.max(part, 0.01); holding.restart(); if (!sending.running) sending.start(); }
    Timer { id: holding; interval: 2500 }
    Timer {
        id: sending
        interval: 120
        property real sent: -1
        onTriggered: {
            if (root.dim < 0 || root.dim === sent) return;
            sent = root.dim;
            // 1 leaves out Plasma's own popup
            for (const s of root.screens) root.run(["busctl", "--user", "call", "org.kde.ScreenBrightness", s.path, "org.kde.ScreenBrightness.Display", "SetBrightness", "iu", String(Math.round(sent * s.max)), "1"]);
            restart();
        }
    }
    Timer { id: nightly; interval: 1500; onTriggered: asking.running = true }
    function toggleNight() {
        const on = !night.enabled;
        night = Object.assign({}, night, { enabled: on });
        nightly.restart();
        // Safe in tests too, as those have settings of their own
        Quickshell.execDetached(["kwriteconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active", "--type", "bool", "--notify", String(on)]);
    }
    readonly property var profiles: PowerProfiles.hasPerformanceProfile ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance] : [PowerProfile.PowerSaver, PowerProfile.Balanced]
    readonly property var profileNames: ({ [PowerProfile.PowerSaver]: "Power saver", [PowerProfile.Balanced]: "Balanced", [PowerProfile.Performance]: "Performance" })
    readonly property var profileIcons: ({ [PowerProfile.PowerSaver]: "battery-profile-powersave-symbolic", [PowerProfile.Balanced]: "speedometer-symbolic", [PowerProfile.Performance]: "battery-profile-performance-symbolic" })
    function percent(v) { return Math.round(v * 100) + "%"; }

    // Each: name, icon, there (this PC has it), and for tiles on, note, press, more;
    // for sliders value (0 to 1), text, slide, press (its icon), more
    readonly property var items: {
        const all = {
            volume: { slider: true, name: "Volume", icon: Audio.icon, there: true, usable: Audio.ready, off: Audio.muted, value: Audio.volume * 100 / Config.v.volumeMax, text: percent(Audio.volume),
                slide: v => Audio.set(v * Config.v.volumeMax / 100), press: () => Audio.mute(), more: () => page("kcm_pulseaudio"), list: Audio.sinks.length > 1 || Config.v.quickMixer && Audio.apps.length > 0 },
            microphone: { slider: true, name: "Microphone", icon: Audio.micMuted ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic", there: Audio.micReady, usable: Audio.micReady, off: Audio.micMuted, value: Audio.mic / Audio.micTop, text: percent(Audio.mic),
                slide: v => Audio.setMic(v * Audio.micTop), press: () => Audio.muteMic(), more: () => page("kcm_pulseaudio") },
            brightness: { slider: true, name: "Brightness", icon: "high-brightness-symbolic", there: screens.length > 0, usable: true, value: brightness, text: percent(brightness),
                slide: v => setBrightness(v), press: () => {}, more: () => page("kcm_kscreen") },
            vibrance: { slider: true, name: "Digital vibrance", icon: "color-management-symbolic", there: Vibrance.ok, usable: true, off: Config.v.vibrance === 50, value: Config.v.vibrance / 100, text: Config.v.vibrance + "%",
                slide: v => Config.set("vibrance", Math.round(v * 100)), press: () => Config.set("vibrance", 50), more: () => { Ui.sheet = ""; Ui.openSettings("quick"); } },
            equalizer: { name: "Equalizer", icon: "view-media-equalizer", there: Lab.there, on: Config.v.eqOn, note: Config.v.eqOn ? Lab.problem ? "Not working" : Lab.preset || "Your own" : "Off",
                press: () => Config.set("eqOn", !Config.v.eqOn), more: () => lab() },
            micfx: { name: "Mic effect", icon: "audio-input-microphone-symbolic", there: Lab.there, on: Lab.effectOn, note: Lab.effectOn ? Lab.effect.charAt(0).toUpperCase() + Lab.effect.slice(1) : "Off",
                press: () => Lab.toggleEffect(), more: () => lab() },
            share: { name: "Share sound", icon: "emblem-shared-symbolic", there: Lab.there, on: Config.v.shareOn, note: !Config.v.shareOn ? "Off" : Lab.shared.length ? Lab.shared.join(", ") : "Pick an app",
                press: () => { Config.set("shareOn", !Config.v.shareOn); if (Config.v.shareOn && !Lab.shared.length) lab(); }, more: () => lab() },
            network: { name: wifi ? "Wi-Fi" : "Network", icon: wifi ? "network-wireless-symbolic" : "network-wired-symbolic", there: Networking.devices.values.length > 0, on: wifi ? Networking.wifiEnabled : !!link,
                note: wifi && !Networking.wifiEnabled ? "Off" : link ? "Connected" : "Not connected",
                press: () => { if (!wifi) page("kcm_networkmanagement"); else if (!pretend) Networking.wifiEnabled = !Networking.wifiEnabled; }, more: () => page("kcm_networkmanagement") },
            bluetooth: { name: "Bluetooth", icon: "network-bluetooth-symbolic", there: !!radio, on: radio?.enabled ?? false, note: !radio?.enabled ? "Off" : paired.length ? paired[0].name : "On",
                press: () => { if (!pretend) radio.enabled = !radio.enabled; }, more: () => page("kcm_bluetooth") },
            night: { name: "Night light", icon: "redshift-status-on-symbolic", there: night.available, on: night.enabled, note: !night.enabled ? "Off" : night.running ? "On" : "Waits for sunset",
                press: () => toggleNight(), more: () => page("kcm_nightlight") },
            quiet: { name: "Do not disturb", icon: Config.v.noticeQuiet ? "notifications-disabled-symbolic" : "notifications-symbolic", there: Config.v.notices, on: Config.v.noticeQuiet, note: Config.v.noticeQuiet ? "Only urgent ones" : "Off",
                press: () => Config.set("noticeQuiet", !Config.v.noticeQuiet), more: () => { Ui.sheet = ""; Ui.openSettings("system"); } },
            awake: { name: "Keep awake", icon: "view-visible-symbolic", there: true, on: awake, note: awake ? "Screen stays on" : "Off", press: () => awake = !awake, more: () => page("kcm_powerdevilprofilesconfig") },
            power: { name: "Power mode", icon: profileIcons[PowerProfiles.profile] ?? "speedometer-symbolic", there: true, on: PowerProfiles.profile !== PowerProfile.Balanced, note: profileNames[PowerProfiles.profile] ?? "",
                press: () => { const next = profiles[(profiles.indexOf(PowerProfiles.profile) + 1) % profiles.length]; if (pretend) run(["profile", profileNames[next]]); else PowerProfiles.profile = next; }, more: () => page("kcm_powerdevilprofilesconfig") },
            player: { name: "Miniplayer", icon: "emblem-music-symbolic", there: true, on: !Config.v.mediaHidden, note: Config.v.mediaHidden ? "Hidden" : Media.title || "No song", press: () => Config.set("mediaHidden", !Config.v.mediaHidden), more: () => { Ui.sheet = ""; Ui.openSettings("media"); } },
            screenshot: { name: "Screenshot", icon: "camera-photo-symbolic", there: true, note: "Pick an area", press: () => { Ui.sheet = ""; later.args = ["spectacle", "-r"]; later.start(); }, more: () => { Ui.sheet = ""; run(["spectacle", "--launchonly"]); } },
            lock: { name: "Lock", icon: "system-lock-screen-symbolic", there: true, note: "Lock the screen", press: () => { Ui.sheet = ""; run(["loginctl", "lock-session"]); }, more: () => {} },
            session: { name: "Power", icon: "system-shutdown-symbolic", there: true, note: "Shut down, restart", press: () => { Ui.sheet = ""; run(["busctl", "--user", "call", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt", "promptAll"]); }, more: () => {} }
        };
        for (const c of Config.v.custom) all["custom:" + c.name] = { name: c.name, icon: c.icon || "system-run-symbolic", there: true, note: "Your command", press: () => run(["sh", "-c", c.left || c.command]), more: () => { Ui.sheet = ""; Ui.openSettings("custom"); } };
        return all;
    }
    // The popup must be gone before a picture is taken
    Timer { id: later; property var args; interval: 350; onTriggered: root.run(args) }

    // Which are shown, and in what order. Ones this PC lacks stay in the list.
    readonly property var chosen: Config.v.quickItems.split(",").map(s => s.trim()).filter((s, i, l) => s && l.indexOf(s) === i)
    readonly property string shownText: chosen.filter(i => items[i]?.there).join(",")
    readonly property string spareText: Object.keys(items).filter(i => items[i].there && !chosen.includes(i)).join(",")
    // Text in between, so a moving slider does not rebuild the lists
    readonly property var shown: shownText ? shownText.split(",") : []
    readonly property var spare: spareText ? spareText.split(",") : []
    function save(list) { Config.set("quickItems", list.join(",")); }
    function add(id) { if (!chosen.includes(id)) save(chosen.concat([id])); }
    function remove(id) { save(chosen.filter(i => i !== id)); }
    function arrange(order) { let n = 0; save(chosen.map(i => shown.includes(i) ? order[n++] : i)); }
}
