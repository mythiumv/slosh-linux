import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import "../services/procs.js" as Sorting

// The list of everything that runs
Item {
    id: root
    property bool showing: false
    property string selected: ""
    property var folded: Procs.kept.folded
    property var unfolded: ({})
    property string sort: "cpu"
    property bool up: false
    readonly property string wanted: Config.v.tasksSort     // Also changed from the settings
    onWantedChanged: if (wanted !== sort) { sort = wanted; up = wanted === "name"; }
    Component.onCompleted: { sort = wanted; up = wanted === "name"; }
    property var table: ({})        // What is shown, with ended ones while the list stands still
    property var keys: []
    property var counts: ({ apps: 0, background: 0, system: 0 })
    property string said: ""
    property var asking: null       // { row, only } that waits for a yes
    // Nothing moves away from under the cursor
    readonly property bool still: over.pointing || menu.visible || asking !== null
    readonly property var current: table[selected] ?? null
    readonly property alias list: list
    readonly property alias field: find
    readonly property alias menu: menu
    onStillChanged: if (!still) arrange()
    onShowingChanged: if (showing) arrange()

    readonly property var known: ({ cpu: ["CPU", 74], memory: ["Memory", 88], disk: ["Disk", 88], gpu: ["GPU", 68], threads: ["Threads", 72], pid: ["PID", 78], user: ["User", 96] })
    readonly property var columns: {
        const out = [];
        let left = width - 200;
        for (const c of Config.v.tasksColumns.toLowerCase().split(/[,;]/).map(s => s.trim())) {
            if (!known[c] || out.includes(c) || c === "gpu" && Procs.now && !Procs.gpus) continue;
            if ((left -= known[c][1] * Config.v.fontScale) < 0) break;
            out.push(c);
        }
        return out;
    }
    function wide(c) { return known[c][1] * Config.v.fontScale; }
    readonly property real sums: columns.reduce((s, c) => s + wide(c), 0)

    function size(b) { return b >= 1073741824 ? (b / 1073741824).toFixed(1) + " GB" : b >= 1048576 ? (b / 1048576).toFixed(b < 10485760 ? 1 : 0) + " MB" : Math.round(b / 1024) + " KB"; }
    function rate(b) { return b < 51200 ? "0 MB/s" : (b / 1048576).toFixed(1) + " MB/s"; }
    function words(c, r) {
        const v = r[c];
        if (v === null || v === undefined) return "-";
        switch (c) {
        case "cpu": return v < 0.05 ? "0%" : v.toFixed(1) + "%";
        case "gpu": return v < 0.05 ? "0%" : v.toFixed(v < 10 ? 1 : 0) + "%";
        case "memory": return v ? size(v) : "-";
        case "disk": return rate(v);
        }
        return String(v);
    }
    // How busy, 0 to 1, for the shade
    function heat(c, r) {
        const v = r[c] ?? 0;
        switch (c) {
        case "cpu": return v / (Config.v.tasksCpu === "whole PC" ? 50 : 100);
        case "gpu": return v / 60;
        case "memory": return v / Math.max((Procs.now?.mem.total ?? 1) / 6, 1);
        case "disk": return v < 51200 ? 0 : 0.1 + v / 1e8;
        }
        return 0;
    }
    function total(c) {
        const n = Procs.now;
        if (!n) return "";
        switch (c) {
        case "cpu": return Math.round(n.cpu.load) + "%";
        case "memory": return Math.round(100 * (n.mem.total - n.mem.free) / n.mem.total) + "%";
        case "disk": return Math.round(Math.max(0, ...n.disks.map(d => d.active))) + "%";
        case "gpu": return n.gpu ? Math.round(n.gpu.load ?? 0) + "%" : "";
        case "threads": return String(n.cpu.threads);
        }
        return "";
    }

    function arrange() {
        const o = Sorting.order(Procs.table, { search: find.input.text, sort: sort, up: up, groups: Config.v.tasksGroups, tree: Config.v.tasksTree, folded: folded, unfolded: unfolded });
        counts = o.counts;
        table = Procs.table;
        if (JSON.stringify(o.keys) !== JSON.stringify(keys)) keys = o.keys;
        if (selected && !table[selected]) selected = "";
    }
    Connections {
        target: Procs
        enabled: root.showing
        function onTableChanged() {
            if (!root.still || !root.keys.length) { root.arrange(); return; }
            // The same rows with new numbers. Those that ended stay, dimmed, until the cursor leaves.
            const next = Object.assign({}, Procs.table);
            for (const k of root.keys) if (!next[k] && root.table[k]) next[k] = Object.assign({}, root.table[k], { gone: true, cpu: 0, disk: 0, gpu: 0, safe: 3 });
            root.table = next;
        }
        function onEnded(name, count) {
            root.said = count === 0 ? name + " could not be ended" : count === 1 ? name + " was ended" : name + " and its " + count + " processes were ended";
            quiet.restart();
        }
    }
    Timer { id: quiet; interval: 5000; onTriggered: root.said = "" }
    onSortChanged: arrange()
    onUpChanged: arrange()
    onFoldedChanged: arrange()
    onUnfoldedChanged: arrange()
    readonly property string shape: [Config.v.tasksGroups, Config.v.tasksTree].join()
    onShapeChanged: arrange()

    function by(c) {
        if (sort === c) { up = !up; return; }
        sort = c;
        up = c === "name" || c === "user";
        // Remembered, unless the settings do not know it
        Config.set("tasksSort", c);
    }
    function fold(key) {
        if (key.startsWith("h:")) { const kind = key.slice(2); folded = Object.assign({}, folded, { [kind]: !folded[kind] }); Procs.keep({ folded: folded }); }
        else unfolded = Object.assign({}, unfolded, { [key]: !unfolded[key] });
    }
    function step(by) {
        const rows = keys.filter(k => !k.startsWith("h:"));
        if (!rows.length) return;
        const at = rows.indexOf(selected);
        selected = rows[at < 0 ? (by > 0 ? 0 : rows.length - 1) : Math.max(0, Math.min(at + by, rows.length - 1))];
        list.positionViewAtIndex(keys.indexOf(selected), ListView.Contain);
    }
    function end(row, only) {
        if (!row || row.safe !== 0) return;
        if (Config.v.tasksConfirm && row.kind === "system") { asking = { row: row, only: !!only }; sure.forceActiveFocus(); }
        else Procs.end(row, only);
    }
    function why(row) { return !row ? "" : row.safe === 1 ? "Part of the desktop, which would go with it" : row.safe === 2 ? "Belongs to " + (row.user === "root" ? "the system" : row.user) + ", so it can't be ended from here" : ""; }

    Keys.onPressed: e => {
        e.accepted = true;
        if (e.key === Qt.Key_Down) step(1);
        else if (e.key === Qt.Key_Up) step(-1);
        else if (e.key === Qt.Key_PageDown) step(12);
        else if (e.key === Qt.Key_PageUp) step(-12);
        else if (e.key === Qt.Key_Delete && current) end(current);
        else if (e.key === Qt.Key_Escape) { if (menu.visible) menu.visible = false; else if (find.input.text) find.input.text = ""; else selected = ""; }
        else if (e.key === Qt.Key_Right && current?.count > 1 && !unfolded[selected]) fold(selected);
        else if (e.key === Qt.Key_Left && unfolded[selected]) fold(selected);
        else if (e.key === Qt.Key_Left && current?.parent && Config.v.tasksTree) selected = current.parent;
        else if (e.key === Qt.Key_F && e.modifiers & Qt.ControlModifier) find.input.forceActiveFocus();
        // Typing looks for something, as in the launcher
        else if (e.text.length === 1 && e.text > " " && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier))) { find.input.forceActiveFocus(); find.input.text += e.text; }
        else e.accepted = false;
    }

    Field {
        id: find
        width: Math.min(280, parent.width - ender.width - 12); height: 32
        hint: "Name, PID or command"
        live: true
        input.onTextChanged: root.arrange()
        input.Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) { input.text = ""; root.forceActiveFocus(); e.accepted = true; }
            else if (e.key === Qt.Key_Down || e.key === Qt.Key_Up || e.key === Qt.Key_Return) { root.forceActiveFocus(); if (e.key !== Qt.Key_Return || !root.selected) root.step(e.key === Qt.Key_Up ? -1 : 1); e.accepted = true; }
        }
    }
    Btn {
        id: ender
        anchors.right: parent.right
        implicitHeight: 32
        text: root.current?.parent ? "End process" : "End Task"
        icon: "process-stop-symbolic"
        usable: root.current?.safe === 0
        on: usable
        onClicked: root.end(root.current)
    }
    Item {
        id: head
        y: 40; width: parent.width; height: 44
        Heading { text: "Name"; lead: true; width: parent.width - root.sums; on: root.sort === "name"; up: root.up; onClicked: root.by("name") }
        Row {
            anchors.right: parent.right
            Repeater {
                model: root.columns
                Heading { required property string modelData; text: root.known[modelData][0]; total: root.total(modelData); width: root.wide(modelData); on: root.sort === modelData; up: root.up; onClicked: root.by(modelData) }
            }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Config.v.cardColor }
    }
    ListView {
        id: list
        y: head.y + head.height + 2
        width: parent.width; height: parent.height - y - 28
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        cacheBuffer: 320
        model: ScriptModel { values: root.keys }
        HoverHandler {
            id: over
            // A window that opened under a resting cursor is not being pointed at
            property bool pointing: false
            property point last: Qt.point(-1, -1)
            onHoveredChanged: { pointing = false; last = Qt.point(-1, -1); }
            onPointChanged: { const p = point.position; if (hovered && last.x >= 0 && (p.x !== last.x || p.y !== last.y)) pointing = true; last = Qt.point(p.x, p.y); }
        }
        delegate: Item {
            id: line
            required property string modelData
            readonly property bool title: modelData.startsWith("h:")
            readonly property var row: root.table[modelData] ?? null
            readonly property bool child: !!row?.parent && Config.v.tasksTree
            readonly property bool chosen: root.selected === modelData
            readonly property bool folds: !title && (row?.count ?? 1) > 1
            width: ListView.view.width
            height: title ? 38 : 30
            opacity: row?.gone ? 0.35 : 1
            Rectangle {
                anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: 1
                visible: !line.title
                radius: Math.min(height / 2, Math.max(Config.v.panelCorner - 8, 4))
                color: line.chosen ? Qt.lighter(Config.v.cardColor, 1.5) : area.containsMouse ? Config.v.cardColor : "transparent"
            }
            Chevron {
                visible: line.folds || line.title
                x: 12; anchors.verticalCenter: name.verticalCenter
                size: 9; rotation: (line.title ? !root.folded[line.modelData.slice(2)] : !!root.unfolded[line.modelData]) ? 180 : 90
            }
            Picture { visible: !line.title && !line.child; x: 30; anchors.verticalCenter: parent.verticalCenter; size: 18; source: line.row?.icon || "applications-system-symbolic"; opacity: line.row?.icon ? 1 : 0.5 }
            Txt {
                id: name
                x: line.title ? 30 : line.child ? 72 : 56
                width: parent.width - x - root.sums - 8
                y: line.title ? 14 : 0; height: line.title ? 20 : parent.height
                size: line.title ? 12 : 13
                dim: line.title || line.child
                font.weight: line.title ? Font.DemiBold : Font.Normal
                text: line.title ? Sorting.kinds.find(k => k[0] === line.modelData.slice(2))[1] + "  " + (root.counts[line.modelData.slice(2)] ?? 0)
                    : !line.row ? "" : line.row.name + (line.folds ? "  (" + line.row.count + ")" : "") + (line.row.gone ? "  ended" : "")
            }
            Row {
                visible: !line.title
                anchors.right: parent.right
                height: parent.height
                Repeater {
                    model: line.title ? [] : root.columns
                    Item {
                        id: cell
                        required property string modelData
                        width: root.wide(modelData); height: line.height
                        readonly property real warm: Config.v.tasksHeat && line.row ? Math.min(root.heat(modelData, line.row), 1) : 0
                        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 9; visible: cell.warm > 0.01; color: Qt.alpha(Tint.accent, 0.04 + 0.3 * Math.sqrt(cell.warm)) }
                        Txt { anchors.fill: parent; anchors.leftMargin: 4; anchors.rightMargin: 12; horizontalAlignment: Text.AlignRight; font.features: ({ tnum: 1 }); text: line.row ? root.words(cell.modelData, line.row) : ""; dim: cell.warm < 0.01 }
                    }
                }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPressed: e => {
                    root.forceActiveFocus();
                    if (line.title) { root.fold(line.modelData); return; }
                    root.selected = line.modelData;
                    if (e.button === Qt.RightButton) { const p = mapToItem(root, e.x, e.y); menu.open(line.row, p.x, p.y); }
                    else if (line.folds && e.x < 28) root.fold(line.modelData);
                }
                onDoubleClicked: e => { if (line.folds && e.x >= 28) root.fold(line.modelData); }
            }
        }
        Rectangle {     // Where in the list this is
            visible: list.contentHeight > list.height
            anchors.right: parent.right
            y: list.height * list.visibleArea.yPosition
            width: 4; height: Math.max(list.height * list.visibleArea.heightRatio, 24); radius: 2
            color: Qt.alpha(Config.v.textColor, list.moving || over.hovered ? 0.35 : 0.12)
        }
    }
    Txt { anchors.centerIn: list; visible: !root.keys.length; dim: true; text: Procs.now ? "Nothing found" : "Looking around" }
    Txt {
        x: 12; anchors.bottom: parent.bottom; height: 20
        width: parent.width - 24
        size: 11; dim: true
        text: root.said || root.why(root.current) || (Procs.now ? Procs.now.count + " processes" + (over.pointing ? ". The order holds still while you point at it" : "") : "")
    }

    // Right click
    MouseArea { anchors.fill: parent; visible: menu.visible; acceptedButtons: Qt.AllButtons; onPressed: menu.visible = false; onWheel: menu.visible = false }
    Rectangle {
        id: menu
        property var row: null
        readonly property var items: !row ? [] : [
            { text: "End Task", icon: "process-stop-symbolic", there: !row.parent, usable: row.safe === 0, run: () => root.end(row) },
            { text: "End process", icon: "window-close-symbolic", there: !!row.parent || row.count > 1, usable: row.safe === 0, run: () => root.end(row, true) },
            { text: "Copy PID", icon: "edit-copy-symbolic", there: true, usable: true, run: () => Quickshell.clipboardText = String(row.pid) },
            { text: "Open file location", icon: "folder-open-symbolic", there: true, usable: !!row.exe, run: () => Procs.showFile(row.exe) }
        ].filter(i => i.there)
        function open(r, x0, y0) { row = r; visible = true; x = Math.max(0, Math.min(x0, root.width - width)); y = y0 + height > root.height ? Math.max(0, y0 - height) : y0; }
        visible: false
        width: 210; height: rows.height + 12
        radius: Math.min(Config.v.panelCorner, 18)
        color: Qt.lighter(Config.v.panelColor, 1.15)
        border.width: 1; border.color: Qt.lighter(Config.v.cardColor, 1.3)
        Column {
            id: rows
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: menu.items
                Rectangle {
                    required property var modelData
                    width: rows.width; height: 32
                    radius: Math.max(menu.radius - 6, 4)
                    opacity: modelData.usable ? 1 : 0.4
                    color: at.containsMouse && modelData.usable ? Config.v.cardColor : "transparent"
                    Glyph { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 16; source: parent.modelData.icon }
                    Txt { x: 36; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.text }
                    MouseArea { id: at; anchors.fill: parent; hoverEnabled: true; onClicked: if (parent.modelData.usable) { menu.visible = false; parent.modelData.run(); } }
                }
            }
        }
    }

    // Ending a part of the system asks first
    Rectangle {
        anchors.fill: parent
        visible: root.asking !== null
        color: Qt.alpha(Config.v.panelColor, 0.75)
        MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: root.asking = null; onWheel: {} }
        Rectangle {
            id: sure
            anchors.centerIn: parent
            width: Math.min(380, parent.width - 24); height: question.height + 86
            radius: Math.min(Config.v.panelCorner, 20)
            color: Config.v.cardColor
            function yes() { const a = root.asking; root.asking = null; root.forceActiveFocus(); Procs.end(a.row, a.only); }
            function no() { root.asking = null; root.forceActiveFocus(); }
            Keys.onReturnPressed: yes()
            Keys.onEnterPressed: yes()
            Keys.onPressed: e => { if (e.key === Qt.Key_Escape) no(); e.accepted = true; }
            MouseArea { anchors.fill: parent }
            Column {
                id: question
                x: 20; y: 18; width: parent.width - 40; spacing: 6
                Txt { width: parent.width; size: 15; font.weight: Font.DemiBold; text: "End " + (root.asking?.row.name ?? "") + "?" }
                Txt { width: parent.width; wrapMode: Text.WordWrap; elide: Text.ElideNone; dim: true; text: "It is part of the system. Something may stop working until you log in again." }
            }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 16
                anchors.bottom: parent.bottom; anchors.bottomMargin: 16
                spacing: 8
                Btn { text: "Cancel"; color: Qt.lighter(Config.v.cardColor, 1.4); onClicked: sure.no() }
                Btn { text: "End it"; on: true; onClicked: sure.yes() }
            }
        }
    }
}
