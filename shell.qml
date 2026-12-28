//@ pragma UseQApplication
//@ pragma AppId slosh
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.bar
import qs.panels
import qs.services
import qs.settings
import qs.tasks
import qs.tests

ShellRoot {
    id: root
    // Of their own, so other settings do not rebuild the bars
    readonly property string edge: Config.v.edge
    readonly property string wantedScreens: Config.v.screens

    Variants {
        id: everyBar
        model: {
            const want = root.wantedScreens.split(",").map(s => s.trim()).filter(s => s);
            const some = Quickshell.screens.filter(s => want.includes(s.name));
            // Never leave no bar at all. An open window cannot change edges, so
            // every edge gets a window of its own.
            return (some.length ? some : Quickshell.screens).map(s => ({ screen: s, edge: root.edge }));
        }
        Bar { required property var modelData; screen: modelData.screen; edge: modelData.edge }
    }
    LauncherPanel {}
    TelemetryPanel {}
    MenuPanel { id: menuPanel }
    NoticesPanel {}
    CalendarPanel { id: calendarPanel }
    SearchPanel {}
    TrayPanel {}
    QuickPanel { id: quickPanel }
    ClipboardPanel { id: clipboardPanel }
    EmojiPanel { id: emojiPanel }
    PowerPanel { id: powerPanel }
    WallPanel { id: wallPanel }
    // Starts these with the bar
    readonly property bool vibrance: Vibrance.ok
    readonly property string switcher: Switcher.state
    readonly property var keys: Hotkeys.busy
    LazyLoader { id: settingsLoader; active: Ui.settings; SettingsWindow {} }
    LazyLoader { id: tasksLoader; active: Ui.tasks; TaskWindow {} }
    readonly property bool lab: Lab.there
    readonly property bool clips: Clips.there
    readonly property string look: Look.written
    readonly property bool fetch: Walls.fetch
    readonly property string snap: Snap.done
    readonly property bool news: Updates.there
    LazyLoader { id: levelLoader; active: Levels.on; LevelPanel {} }

    // qs -c slosh ipc call slosh launcher
    IpcHandler {
        target: "slosh"
        function launcher(): void { Ui.toggle("launcher", null, 0); }
        function search(): void { Ui.toggle("search", null, 0); }
        function quick(): void { Ui.toggle("quick", null, 0); }
        // Anything in quick settings: press night, slide volume 40
        function press(item: string): string { const i = Quick.items[item]; if (!i?.there) return "Not here: " + item; i.press(); return item; }
        function slide(item: string, percent: int): string { const i = Quick.items[item]; if (!i?.there || !i.slider) return "Not here: " + item; i.slide(Math.max(0, Math.min(percent, 100)) / 100); return item; }
        // An app by its desktop file: open firefox
        function open(id: string): string { const app = DesktopEntries.byId(id); if (!app) return "No such app: " + id; Launch.open(app); return app.name; }
        function calendar(): void { Ui.toggle("calendar", null, 0); }
        // In minutes: timer 10. 0 stops it.
        function timer(minutes: real): string { if (minutes > 0) Countdown.start(Math.min(Math.round(minutes * 60), 86400)); else Countdown.stop(); return Countdown.on ? Countdown.text : "stopped"; }
        function updates(): string { Updates.check(true); return "Looking. A notification tells you."; }
        function clipboard(): void { Ui.toggle("clipboard", null, 0); }
        function emoji(): void { Ui.toggle("emoji", null, 0); }
        function wallpapers(): void { Ui.toggle("wallpapers", null, 0); }
        function power(): string { Ui.toggle("power", null, 0); return Ui.sheet || "closed"; }
        function tasks(): void { Actions.taskManager(); }
        function telemetry(): void { Ui.toggle("telemetry", null, 0); }
        function settings(): void { Ui.openSettings(); }
        function page(name: string): void { Ui.openSettings(name); }
        function close(): void { Ui.sheet = ""; Ui.settings = false; Ui.tasks = false; }
        function profile(name: string): void { if (Config.profiles.includes(name)) Config.loadProfile(name); }
        // Values are JSON: set bounce 60, set accent '"#ff0000"'
        function set(key: string, value: string): string {
            try { Config.set(key, JSON.parse(value)); } catch (e) { return "Not JSON: " + value; }
            Config.flush();
            Devices.flush();
            return key + " = " + JSON.stringify(Config.v[key]);
        }
        function get(key: string): string { return JSON.stringify(Config.v[key]) ?? "no such setting"; }
        function undo(): void { Config.undo(); }
    }
    // Only for tests/stress.py
    LazyLoader {
        active: Quickshell.env("SLOSH_TEST") === "1"
        component: Component { Probe { bars: everyBar; settings: settingsLoader; quick: quickPanel; menu: menuPanel; parts: ({ settings: settingsLoader, clipboard: clipboardPanel, emoji: emojiPanel, power: powerPanel, walls: wallPanel, calendar: calendarPanel, level: levelLoader, tasks: tasksLoader }) } }
    }
}
