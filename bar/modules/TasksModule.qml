import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

import org.kde.taskmanager as TM
Grid {
    id: root
    required property var bar
    columns: bar.upright ? 1 : 99
    spacing: 0
    // Too many apps for the bar: titles give way first, then the space between
    // the icons, then their size
    readonly property bool titles: Config.v.appTitles && !bar.upright
    readonly property int windowed: { let n = 0; for (let i = 0; titles && i < tasks.count; i++) if (tasks.itemAt(i) && !tasks.itemAt(i).launcher) n++; return n; }
    readonly property real cell: Math.min(Config.v.iconSize + Config.v.iconGap, Math.max(Math.floor(bar.appRoom / Math.max(tasks.count, 1)), 14))
    readonly property int icon: Math.min(Config.v.iconSize, Math.max(cell - 4, 10))
    readonly property real titleRoom: windowed ? Math.min(Config.v.titleWidth, Math.floor((bar.appRoom - tasks.count * cell) / windowed) - 8) : 0
    readonly property var pins: Config.v.pinned.split(",").map(s => s.trim()).filter(s => s).map(s => "applications:" + s.replace(/\.desktop$/, "") + ".desktop")
    function idOf(url) { const m = /applications:(.+)\.desktop/.exec(String(url)); return m ? m[1] : ""; }
    function setPinned(id, yes) {
        const now = Config.v.pinned.split(",").map(s => s.trim().replace(/\.desktop$/, "")).filter(s => s && s !== id);
        Config.set("pinned", (yes ? now.concat([id]) : now).join(","));
    }

    // Order. The model keeps open apps where they were when the pins change.

    onPinsChanged: arranging.restart()
    Timer { id: arranging; interval: 60; onTriggered: root.arrange() }
    function appAt(row) { return idOf(tm.data(tm.makeModelIndex(row), TM.AbstractTasksModel.LauncherUrlWithoutIcon) ?? ""); }
    function arrange() {
        if (carrying >= 0) return;      // letGo() asks again
        const wanted = pins.map(idOf), rows = [];
        for (let i = 0; i < tm.count; i++) rows.push(appAt(i));
        const now = rows.filter((a, i) => wanted.includes(a) && rows.indexOf(a) === i);
        if (now.join() === wanted.filter(a => now.includes(a)).join()) return;
        let to = 0;
        for (const app of wanted) for (let i = to; i < rows.length; i++) if (rows[i] === app) {
            if (i !== to && tm.move(i, to)) rows.splice(to, 0, rows.splice(i, 1)[0]);
            to++;
        }
    }

    // Dragging. The model swaps what the places show instead of moving them,
    // so this follows the app from place to place.

    property int carrying: -1       // Its place now
    property string cargo: ""
    property real grip: 0           // Where in the icon it was grabbed
    property real carriedTo: 0      // Its start along the bar
    function keyAt(row) {
        const i = tm.makeModelIndex(row);
        return appAt(row) + "|" + (tm.data(i, TM.AbstractTasksModel.WinIdList) ?? []);
    }
    function sizeAt(row) { const t = tasks.itemAt(row); return t ? (bar.upright ? t.height : t.width) : 0; }
    function startOf(row) { let s = 0; for (let i = 0; i < row; i++) s += sizeAt(i); return s; }
    function drag(phase, row, at) {
        if (phase === "start") {
            grip = at - startOf(row);
            carriedTo = startOf(row);
            cargo = keyAt(row);
            carrying = row;
        } else if (carrying < 0) return;
        else if (phase === "end") { letGo(); return; }
        if (keyAt(carrying) !== cargo) {        // Apps opened or closed meanwhile
            let found = -1;
            for (let i = 0; i < tm.count; i++) if (keyAt(i) === cargo) found = i;
            carrying = found;
            if (found < 0) { letGo(); return; }
        }
        const size = sizeAt(carrying);
        carriedTo = Math.max(0, Math.min(at - grip, startOf(tm.count) - size));
        for (let n = 0; n < tm.count; n++) {
            const mid = carriedTo + size / 2, here = carrying;
            const past = (to, way) => {
                const other = sizeAt(to);
                return other > 0 && (startOf(to) + other / 2 - mid) * way < 0.3 * Math.min(other, size);
            };
            const to = here + 1 < tm.count && past(here + 1, 1) ? here + 1 : here > 0 && past(here - 1, -1) ? here - 1 : here;
            if (to === here || !tm.move(here, to)) break;
            carrying = to;
            tasks.itemAt(here)?.slide((to - here) * size);
        }
        bar.carried = tasks.itemAt(carrying);
    }
    function letGo() {
        const item = tasks.itemAt(carrying), left = carriedTo - startOf(carrying);
        const done = carrying >= 0;
        carrying = -1;
        cargo = "";
        bar.carried = null;
        if (!done) return;
        item?.slide(left);
        const wanted = pins.map(idOf), now = [];
        for (let i = 0; i < tm.count; i++) { const a = appAt(i); if (wanted.includes(a) && !now.includes(a)) now.push(a); }
        const order = now.concat(wanted.filter(a => !now.includes(a)));     // Pins that are not installed stay in the list
        if (order.join() === wanted.join()) return;
        tm.syncLaunchers();
        Config.set("pinned", order.join(","));
    }

    Component { id: everything; TM.TasksModel { groupMode: TM.TasksModel.GroupDisabled; filterHidden: false } }
    TM.TasksModel {
        id: tm
        // Pins set before the model is ready come out in the wrong order
        Component.onCompleted: launcherList = Qt.binding(() => root.pins)
        separateLaunchers: false
        launchInPlace: true
        hideActivatedLaunchers: true
        sortMode: TM.TasksModel.SortManual
        groupMode: Config.v.groupApps ? TM.TasksModel.GroupApplications : TM.TasksModel.GroupDisabled
        groupInline: false
        filterByVirtualDesktop: Config.v.thisDesktop
        virtualDesktop: Desktops.currentId
        filterByScreen: Config.v.thisScreen
        screenGeometry: Qt.rect(root.bar.screen.x, root.bar.screen.y, root.bar.screen.width, root.bar.screen.height)
        filterHidden: false
    }
    Connections {
        target: Hotkeys
        enabled: root.bar.screen === Quickshell.screens[0]
        function onApp(number) {
            const id = root.idOf(root.pins[number - 1] ?? "");
            for (let i = 0; id && i < tasks.count; i++) if (tasks.itemAt(i)?.app === id) { tasks.itemAt(i).call(); return; }
        }
    }
    Repeater {
        id: tasks
        model: tm
        Target {
            id: task
            required property int index
            required property var model
            readonly property bool launcher: model.IsLauncher === true
            readonly property bool active: model.IsActive === true
            readonly property int windows: model.IsGroupParent ? model.ChildCount : launcher ? 0 : 1
            readonly property string app: root.idOf(model.LauncherUrlWithoutIcon ?? "")
            readonly property bool wide: root.titles && !launcher && root.titleRoom >= 24
            bar: root.bar
            custom: true
            focused: active
            drags: true
            onDragged: (phase, area, mouse) => {
                const p = mouse ? area.mapToItem(root, mouse.x, mouse.y) : null;
                root.drag(phase, index, p ? (root.bar.upright ? p.y : p.x) : 0);
            }
            // How far it is drawn from its place
            readonly property real shift: root.carrying === index ? root.carriedTo - root.startOf(index) : sliding.value
            readonly property Springy sliding: Springy { to: 0; period: 45; damping: root.bar.damping; enabled: Config.v.animations }
            function slide(by) { sliding.start(by); }
            onShiftChanged: root.bar.queueLayout()
            transform: Translate { x: root.bar.upright ? 0 : task.shift; y: root.bar.upright ? task.shift : 0 }
            z: carried ? 1 : 0
            tip: windows > 1 ? (model.AppName || model.display) + ", " + windows + " windows" : model.display ?? ""
            width: root.bar.upright ? Config.v.iconSize + 12 : root.cell + (wide ? root.titleRoom + 8 : 0)
            height: root.bar.upright ? root.cell : Config.v.thickness - 12

            function at(child) { return child === undefined ? tm.makeModelIndex(index) : tm.makeModelIndex(index, child); }
            function activate() {
                if (windows > 1) {      // Next window of the group
                    let on = -1;
                    for (let i = 0; i < windows; i++) if (tm.data(at(i), TM.AbstractTasksModel.IsActive)) on = i;
                    tm.requestActivate(at((on + 1) % windows));
                } else if (active) tm.requestToggleMinimized(at());
                else tm.requestActivate(at());
            }
            function pids() {
                const all = windows > 1 ? Array.from({ length: windows }, (_, i) => at(i)) : [at()];
                return all.map(i => tm.data(i, TM.AbstractTasksModel.AppPid)).filter((p, i, l) => p > 1 && l.indexOf(p) === i);
            }
            // Windows of other apps on any desktop, which may have been started from this one
            function others() {
                const all = everything.createObject(root), mine = pids(), out = [];
                for (let i = 0; i < all.count; i++) {
                    const at = all.index(i, 0), id = root.idOf(String(all.data(at, TM.AbstractTasksModel.LauncherUrlWithoutIcon) ?? "")) || all.data(at, TM.AbstractTasksModel.AppId);
                    const pid = all.data(at, TM.AbstractTasksModel.AppPid);
                    if (pid > 1 && id !== app && !mine.includes(pid) && !out.includes(pid)) out.push(pid);
                }
                all.destroy();
                return out;
            }
            function endTask() { Quickshell.execDetached(["python3", "-I", Quickshell.shellPath("scripts/endtask.py")].concat(pids().map(String), "not", others().map(String))); }
            // Some apps answer Close by going to the tray. With no way to hide on
            // Wayland they minimize, and are then as good as closed.
            property bool asked: false
            property bool tucked: false
            readonly property bool small: model.IsMinimized === true
            onSmallChanged: if (!small) tucked = false; else if (asked) tucked = true
            Timer { id: answer; interval: 1500; onTriggered: { if (task.asked && task.small) task.tucked = true; task.asked = false; } }
            function close() { asked = true; answer.restart(); tm.requestClose(at()); }
            // What Super and a number does
            function call() {
                if (launcher) { const e = DesktopEntries.byId(app); if (e) Launch.open(e); else tm.requestActivate(at()); }
                else activate();
            }
            function menu() {
                const list = [], pinned = root.pins.includes("applications:" + app + ".desktop");
                if (windows > 1) for (let i = 0; i < windows; i++) {
                    const w = at(i);
                    list.push({ text: String(tm.data(w, Qt.DisplayRole)), icon: "window-symbolic", run: () => tm.requestActivate(w) });
                }
                if (list.length) list.push({});
                const entry = DesktopEntries.byId(app);
                for (const a of entry?.actions ?? []) list.push({ text: a.name, icon: "arrow-right-symbolic", run: () => Launch.open(a, entry) });
                // Most apps bring one of their own
                if (!(entry?.actions ?? []).some(a => /new.?(empty.?)?window/i.test(a.id + " " + a.name))) list.push({ text: "New window", icon: "window-new-symbolic", run: () => tm.requestNewInstance(at()) });
                if (app) list.push({ text: pinned ? "Unpin" : "Pin", icon: "window-pin-symbolic", run: () => root.setPinned(app, !pinned) });
                if (windows) {
                    list.push({});
                    if (windows === 1) {
                        list.push({ text: "Minimize", icon: "window-minimize-symbolic", run: () => tm.requestToggleMinimized(at()) });
                        list.push({ text: "Maximize", icon: "window-maximize-symbolic", run: () => tm.requestToggleMaximized(at()) });
                        for (let i = 0; Desktops.count > 1 && i < Desktops.count; i++) if (i !== Desktops.current)
                            list.push({ text: "Move to " + Desktops.names[i], icon: "virtual-desktops-symbolic", run: () => tm.requestVirtualDesktops(at(), [Desktops.ids[i]]) });
                    }
                    list.push({ text: "End Task", icon: "process-stop-symbolic", danger: true, run: endTask });
                    list.push({ text: windows > 1 ? "Close all" : "Close", icon: "window-close-symbolic", run: close });
                }
                list.push({}, { text: "Slosh settings", icon: "configure-symbolic", run: () => Ui.openSettings("apps") });
                Ui.openMenu(list, root.bar, middle());
            }
            onGesture: name => {
                if (name === "left") activate();
                else if (name === "middle") tm.requestNewInstance(at());
                else if (name === "right") menu();
            }

            // New apps pop in
            readonly property real pop: popping.value
            readonly property Springy popping: Springy { from: Config.v.animations ? 0.4 : 1; to: 1; damping: root.bar.damping }

            Row {
                anchors.centerIn: parent
                spacing: 8
                Picture {
                    source: task.model.decoration
                    size: root.icon
                    round: Config.v.roundIcons
                    scale: task.grow * task.pop
                    opacity: task.model.IsMinimized === true ? 0.55 : 1
                }
                Txt { visible: task.wide; width: root.titleRoom; text: task.model.display ?? ""; anchors.verticalCenter: parent.verticalCenter }
            }
            Rectangle {
                readonly property bool line: Config.v.indicator === "line"
                readonly property real long: line ? (task.active ? 18 : 10) : task.windows > 1 ? 9 : 4
                visible: Config.v.indicator !== "none" && task.windows > 0 && !task.tucked
                width: root.bar.upright ? 3 : long
                height: root.bar.upright ? long : 3
                radius: 1.5
                x: root.bar.upright ? (root.bar.edge === "right" ? parent.width - 2 : -1) : (parent.width - width) / 2
                y: root.bar.upright ? (parent.height - height) / 2 : root.bar.edge === "top" ? -1 : parent.height - 2
                color: task.model.IsDemandingAttention ? Config.v.warnColor : task.active ? Tint.accent : Config.v.dimColor
                Behavior on width { enabled: Config.v.animations; NumberAnimation { duration: 160 } }
            }
        }
    }
}
