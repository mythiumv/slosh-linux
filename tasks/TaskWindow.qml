import QtQuick
import Quickshell
import org.kde.taskmanager as TM
import qs.core
import qs.services
import qs.panels
import qs.ui

FloatingWindow {
    id: root
    title: "Task manager"
    implicitWidth: Math.max(Procs.kept.width || 1000, 640)
    implicitHeight: Math.max(Procs.kept.height || 680, 440)
    minimumSize: Qt.size(640, 440)
    color: "transparent"
    readonly property bool own: Config.v.ownTitlebar
    readonly property real top: own ? 48 : 12
    readonly property bool leftButtons: Config.v.titleButtons === "left"
    readonly property bool narrow: width < 860
    // "processes", or a part of the PC as in Procs.parts
    property string page: Config.v.tasksPage === "last used" ? Procs.kept.page || "processes" : Config.v.tasksPage === "performance" ? "cpu" : "processes"
    readonly property var pages: ["processes"].concat(Procs.now ? Procs.parts.split("\n") : ["cpu", "memory"])
    onPageChanged: Procs.keep({ page: page })
    onVisibleChanged: if (!visible) Ui.tasks = false
    onWidthChanged: room.restart()
    onHeightChanged: room.restart()
    Timer { id: room; interval: 600; onTriggered: if (!root.maximized && !root.fullscreen && root.visible) Procs.keep({ width: Math.round(root.width), height: Math.round(root.height) }) }

    // Without a frame Plasma leaves out its titlebar
    function frame() { const w = back.Window.window; if (w) w.flags = own ? Qt.Window | Qt.FramelessWindowHint : Qt.Window; }
    property bool made: false
    onOwnChanged: if (made) Qt.callLater(() => { Ui.tasks = false; Qt.callLater(() => Ui.tasks = true); })

    // Wayland does not tell a window that it is minimized, but the list of windows knows
    property bool tucked: false
    readonly property bool seen: visible && !tucked
    function self() {
        for (let i = 0; i < every.count; i++) {
            const at = every.index(i, 0);
            if (every.data(at, TM.AbstractTasksModel.AppPid) === Quickshell.processId && String(every.data(at, 0)).startsWith(title)) return at;
        }
        return null;
    }
    function peek() { const at = self(); tucked = at !== null && every.data(at, TM.AbstractTasksModel.IsMinimized) === true; }
    // Brings it to the front; false when it is there already
    function raise() {
        const at = self();
        if (!at || every.data(at, TM.AbstractTasksModel.IsActive)) return false;
        every.requestActivate(at);
        return true;
    }
    Connections { target: every; function onDataChanged() { Qt.callLater(root.peek); } function onRowsInserted() { Qt.callLater(root.peek); } }
    onSeenChanged: Procs.watching = seen
    readonly property bool listing: seen && page === "processes"
    onListingChanged: Procs.listing = listing
    Component.onCompleted: {
        made = true;
        Procs.windows = root.opened;
        Procs.raise = root.raise;
        Procs.listing = listing;
        Procs.watching = seen;
        list.forceActiveFocus();
    }
    Component.onDestruction: { Procs.watching = false; Procs.listing = false; Procs.windows = () => []; Procs.raise = () => false; }

    TM.TasksModel { id: every; groupMode: TM.TasksModel.GroupDisabled; filterHidden: false }
    function opened() {
        const out = [];
        for (let i = 0; i < every.count; i++) {
            const at = every.index(i, 0), pid = every.data(at, TM.AbstractTasksModel.AppPid);
            if (!(pid > 1)) continue;
            const m = /applications:(.+)\.desktop/.exec(String(every.data(at, TM.AbstractTasksModel.LauncherUrlWithoutIcon) ?? ""));
            out.push({ pid: pid, id: m ? m[1] : "", name: every.data(at, TM.AbstractTasksModel.AppName) || every.data(at, 0) || "" });
        }
        return out;
    }

    Rectangle {
        id: back
        anchors.fill: parent
        color: Config.v.panelColor
        radius: root.own && !root.maximized && !root.fullscreen ? Math.min(Config.v.panelCorner, 18) : 0
        border.width: radius > 0 ? 1 : 0
        border.color: Config.v.cardColor
        Window.onWindowChanged: root.frame()
    }
    function title2(p) {
        const kind = p.split(":")[0], name = p.slice(kind.length + 1);
        const same = pages.filter(q => q.split(":")[0] === kind);
        return kind === "cpu" ? "CPU" : kind === "gpu" ? "GPU" : kind === "memory" ? "Memory"
            : kind === "disk" ? "Disk" + (same.length > 1 ? " " + same.indexOf(p) : "") : Procs.now?.nets.find(n => n.name === name)?.wifi ? "Wi-Fi" : "Network" + (same.length > 1 ? " " + same.indexOf(p) : "");
    }
    function value(p) {
        const h = Procs.history, kind = p.split(":")[0], last = k => (h[k] ?? []).slice(-1)[0] ?? 0;
        if (!Procs.now) return "";
        if (kind !== "net") return Math.round(last(p)) + "%";
        const v = last(p);
        return v >= 1e6 ? (v / 1e6).toFixed(1) + " MB/s" : Math.round(v / 1e3) + " KB/s";
    }

    // The pages, and the blob resting on the open one
    Flickable {
        id: side
        readonly property real tall: 54
        x: 0; y: root.top + 4
        width: root.narrow ? 158 : 204; height: parent.height - y - 8
        contentHeight: 40 + 30 + (root.pages.length - 1) * (tall + 4)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        readonly property int at: root.pages.indexOf(root.page)
        function placeOf(i) { return i === 0 ? 0 : 66 + (i - 1) * (tall + 4); }
        Marker { at: side.placeOf(Math.max(side.at, 0)); size: side.at > 0 ? side.tall : 36; x: 12; width: side.width - 20; radius: side.at > 0 ? Math.max(Config.v.panelCorner - 8, 4) : 18 }
        Item {
            x: 12; width: side.width - 20; height: 36
            Glyph { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 16; source: "view-list-details-symbolic" }
            Txt { x: 38; anchors.verticalCenter: parent.verticalCenter; size: 13; text: "Processes"; dim: root.page !== "processes" && !first.containsMouse }
            MouseArea { id: first; anchors.fill: parent; hoverEnabled: true; onClicked: root.page = "processes" }
        }
        Txt { x: 24; y: 44; size: 11; dim: true; font.weight: Font.DemiBold; text: "Performance" }
        Repeater {
            model: ScriptModel { values: root.pages.slice(1) }
            Item {
                id: entry
                required property string modelData
                required property int index
                x: 12; y: side.placeOf(index + 1); width: side.width - 20; height: side.tall
                Rectangle {
                    visible: !root.narrow
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    width: 58; height: 36; radius: 8
                    color: Qt.alpha(Config.v.textColor, 0.06)
                    Graph {
                        anchors.fill: parent; anchors.margins: 3
                        values: Procs.history[entry.modelData] ?? []
                        highest: entry.modelData.startsWith("net:") ? Math.max(...values, 1e5) : 100
                        line: Tint.accent
                    }
                }
                Column {
                    x: root.narrow ? 14 : 78; width: parent.width - x - 6
                    anchors.verticalCenter: parent.verticalCenter
                    Txt { width: parent.width; size: 13; text: root.title2(entry.modelData); dim: root.page !== entry.modelData && !hover.containsMouse }
                    Txt { width: parent.width; size: 11; dim: true; text: root.value(entry.modelData); font.features: ({ tnum: 1 }) }
                }
                MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: root.page = entry.modelData }
            }
        }
    }
    ProcessPage {
        id: list
        focus: true
        visible: root.page === "processes"
        showing: visible && root.seen
        x: side.width + 6; y: root.top + 4
        width: parent.width - x - 14; height: parent.height - y - 8
    }
    Loader {
        id: performance
        active: root.page !== "processes"
        x: list.x + 2; y: list.y
        width: list.width - 2; height: list.height
        sourceComponent: PerformancePage { part: root.page }
    }

    // Titlebar: drag to move, double click to maximize
    Item {
        visible: root.own
        width: parent.width; height: 48
        MouseArea {
            anchors.fill: parent
            property point from
            onPressed: e => from = Qt.point(e.x, e.y)
            onPositionChanged: e => { if (pressed && Math.abs(e.x - from.x) + Math.abs(e.y - from.y) > 6) root.startSystemMove(); }
            onDoubleClicked: root.maximized = !root.maximized
        }
        Row {
            x: root.leftButtons ? parent.width - width - 20 : 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Image { source: Qt.resolvedUrl("../icons/slosh.svg"); sourceSize: Qt.size(24, 24); anchors.verticalCenter: parent.verticalCenter }
            Txt { text: "Task manager"; size: 16; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            x: root.leftButtons ? 12 : parent.width - width - 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            layoutDirection: root.leftButtons ? Qt.RightToLeft : Qt.LeftToRight
            WindowButton { icon: "window-minimize-symbolic"; onClicked: root.minimized = true }
            WindowButton { icon: root.maximized ? "window-restore-symbolic" : "window-maximize-symbolic"; onClicked: root.maximized = !root.maximized }
            WindowButton { icon: "window-close-symbolic"; onClicked: Ui.tasks = false }
        }
    }
    component WindowButton: Rectangle {
        id: button
        property string icon
        signal clicked()
        width: 28; height: 28; radius: 14
        color: over.containsMouse ? Qt.lighter(Config.v.cardColor, 1.35) : Config.v.cardColor
        scale: over.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        Glyph { anchors.centerIn: parent; source: button.icon; size: 16 }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: button.clicked() }
    }
    // Edges to resize from
    Repeater {
        model: root.own && !root.maximized && !root.fullscreen ? [Edges.Top, Edges.Bottom, Edges.Left, Edges.Right, Edges.Top | Edges.Left, Edges.Top | Edges.Right, Edges.Bottom | Edges.Left, Edges.Bottom | Edges.Right] : []
        MouseArea {
            required property int modelData
            readonly property bool l: modelData & Edges.Left
            readonly property bool r: modelData & Edges.Right
            readonly property bool t: modelData & Edges.Top
            readonly property bool b: modelData & Edges.Bottom
            readonly property bool angle: (l || r) && (t || b)
            readonly property real thick: angle ? 14 : 6
            x: r ? parent.width - thick : 0
            y: b ? parent.height - thick : 0
            width: l || r ? thick : parent.width
            height: t || b ? thick : parent.height
            cursorShape: angle ? (l === t ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor) : l || r ? Qt.SizeHorCursor : Qt.SizeVerCursor
            onPressed: root.startSystemResize(modelData)
        }
    }

    // For tests

    function look() {
        const rows = list.keys.map(k => { const r = list.table[k]; return r ? [k, r.name, r.kind, r.cpu, r.memory, r.disk, r.gpu, r.pid, r.count, r.safe, r.gone ?? false, r.parent ?? ""] : [k]; });
        return { open: visible, page: page, w: width, h: height, rows: rows, counts: list.counts, selected: list.current?.name ?? "", chosen: list.selected, columns: list.columns, search: list.field.input.text, still: list.still, said: list.said, why: list.why(list.current),
            asking: list.asking !== null, menu: list.menu.visible ? list.menu.items.map(i => [i.text, i.usable]) : null, big: performance.item?.big ?? null, small: performance.item?.small ?? null, pages: pages, seen: seen, scroll: [list.list.contentY, list.list.contentHeight, list.list.height], alive: list.list.contentItem.children.length };
    }
    function act(what, value) {
        const mid = (i, x) => { const p = i.mapToItem(null, x ?? i.width / 2, i.height / 2); return [Math.round(p.x), Math.round(p.y)]; };
        switch (what) {
        case "maximize": maximized = value === "1"; return maximized;
        case "minimize": minimized = value === "1"; return minimized;
        case "corner": { const g = every.data(self(), TM.AbstractTasksModel.Geometry); return [g.x, g.y]; }
        case "page": page = value; return page;
        case "row": {       // Middle of the row with this name or key
            const i = list.keys.findIndex(k => k === value || list.table[k]?.name === value);
            if (i < 0) return null;
            list.list.positionViewAtIndex(i, ListView.Contain);
            const item = list.list.itemAtIndex(i);
            return item ? mid(item, 60) : null;
        }
        case "scroll": list.list.contentY = Math.max(0, Math.min(Number(value), list.list.contentHeight - list.list.height)); return list.list.contentY;
        case "column": { const c = list.columns.indexOf(value); let x = list.x + list.width - list.sums + list.columns.slice(0, c).reduce((s, k) => s + list.wide(k), 0) + list.wide(value) / 2; if (value === "name") x = list.x + 40; return [Math.round(x), Math.round(list.y + 70)]; }
        case "menu": { const i = list.menu.items.findIndex(m => m.text === value); return [Math.round(list.x + list.menu.x + 60), Math.round(list.y + list.menu.y + 6 + i * 32 + 16)]; }
        case "end": return [Math.round(list.x + list.width - 40), Math.round(list.y + 16)];
        case "clear": list.field.input.text = ""; list.forceActiveFocus(); return true;
        case "find": list.field.input.text = value; return true;
        }
        return null;
    }
}
