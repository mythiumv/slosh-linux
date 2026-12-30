import QtQuick
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.ui
import "../core/spring.js" as Spring

// The calendar jumps out of the clock, then your notifications come out from behind it
Sheet {
    id: root
    name: "calendar"
    wide: 340
    tall: timer.y + timer.height + 14
    jump: 130
    readonly property real pad: 16
    readonly property real cell: (wide - 2 * pad) / 7
    readonly property real row: 36
    readonly property real page: cell * 7

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
    readonly property string todayKey: Qt.formatDate(clock.date, "yyyy-MM-dd")
    property date today: new Date()
    onTodayKeyChanged: { today = new Date(); aim(); }
    readonly property int week: Qt.locale().firstDayOfWeek % 7

    // Months count from this one. Days are cells: { m, col, row }
    property int month: 0
    property real at: 0
    function first(m) { return new Date(today.getFullYear(), today.getMonth() + m, 1); }
    function day(m, i) { const f = first(m); return new Date(f.getFullYear(), f.getMonth(), 1 - (f.getDay() - week + 7) % 7 + i); }
    function away(d) { return Math.round((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) - Date.UTC(today.getFullYear(), today.getMonth(), today.getDate())) / 86400000); }
    readonly property int home: today.getDate() - 1 + (first(0).getDay() - week + 7) % 7
    readonly property int pointed: hover.hovered && !drag.active ? Math.min(Math.max(Math.floor(hover.point.position.x / cell), 0), 6) + 7 * Math.min(Math.max(Math.floor(hover.point.position.y / row), 0), 5) : -1
    readonly property date told: pointed < 0 ? today : day(month, pointed)
    function when(d) {
        const n = away(d);
        return n === 0 ? "Today" : n === 1 ? "Tomorrow" : n === -1 ? "Yesterday" : n > 0 ? "In " + n + " days" : -n + " days ago";
    }

    // The months and the blob, in pixels. The blob rests on today, wherever that has gone.
    readonly property var pos: Spring.make(0)
    readonly property var l: Spring.make(0)
    readonly property var r: Spring.make(0)
    readonly property var t: Spring.make(0)
    readonly property var b: Spring.make(0)
    readonly property real damping: Math.max(1 - Config.v.bounce / 100, 0.6)
    property bool moving: false
    property rect blob
    property real speed: 0
    property real grabbed: 0
    property real grabbedX: 0
    onPointedChanged: aim()
    onMonthChanged: aim()
    function aim() {
        const i = pointed < 0 ? home : pointed, x = (pointed < 0 ? 0 : month) * page + i % 7 * cell, y = Math.floor(i / 7) * row, lead = Config.v.blobLead, trail = Config.v.blobTrail;
        const mid = (cell - row) / 2, right = x + mid > l.to, down = y > t.to;
        Spring.aim(l, x + mid, right ? trail : lead, damping); Spring.aim(r, x + cell - mid, right ? lead : trail, damping);
        Spring.aim(t, y, down ? trail : lead, damping); Spring.aim(b, y + row, down ? lead : trail, damping);
        moving = true;
    }
    function go(m) { month = Math.min(Math.max(m, -1200), 1200); Spring.aim(pos, month * page, 85, Math.max(damping, 0.75)); moving = true; }
    FrameAnimation {
        running: root.moving && root.visible
        onTriggered: {
            const dt = Config.v.animations ? Math.min(frameTime, 0.05) * Config.v.speed : 60;
            let busy = drag.active;
            if (drag.active) Spring.snap(root.pos, root.grabbed + root.grabbedX - drag.centroid.scenePosition.x);
            for (const s of [root.pos, root.l, root.r, root.t, root.b]) busy = Spring.step(s, dt) || busy;
            const at = root.pos.x / root.page;
            if (frameTime > 0) root.speed += ((at - root.at) / frameTime - root.speed) * Math.min(frameTime * 20, 1);
            root.at = at;
            root.blob = Qt.rect(root.l.x, root.t.x, Math.max(root.r.x - root.l.x, 14), Math.max(root.b.x - root.t.x, 14));
            root.moving = busy;
        }
    }

    // The notifications wait until the calendar has jumped
    property bool risen: false
    readonly property Springy rise: Springy { from: 0; to: root.risen ? 1 : 0; period: root.risen ? 75 : 30; damping: root.risen ? 0.68 : 1; enabled: Config.v.animations }
    Timer { id: up; interval: 200 / Math.max(Config.v.speed, 0.1); onTriggered: root.risen = true }
    onOpenChanged: {
        if (!open) { up.stop(); risen = false; return; }
        today = new Date(); month = 0; speed = 0;
        Spring.snap(pos, 0); aim();
        for (const s of [l, r, t, b]) Spring.snap(s, s.to);
        if (Config.v.animations) up.restart(); else risen = true;
    }

    function look() {
        const p = pile.mapToItem(null, 0, 0), v = view.mapToItem(null, 0, 0), c = root.card;
        return { open: open, month: month, at: at, title: title.text, told: heading.text, moving: moving, dragging: drag.active, blob: [blob.x - at * page, blob.y, blob.width, blob.height], view: [v.x, v.y, cell, row], days: [0, 41].map(i => Qt.formatDate(day(month, i), "yyyy-MM-dd")), home: home,
            card: [c.x, c.y, c.width, c.height], pile: pile.visible ? [p.x, p.y, pile.width, pile.height] : null, rise: rise.value, blur: pile.haze, unread: Notices.unread, clear: spotOf(clearing), timer: spotOf(starter), quiet: spotOf(quieting),
            list: Notices.history.map(e => ({ app: e.now.appName, title: e.now.summary, live: e.n !== null, buttons: e.now.actions.length })), groups: groups.model.values.slice(), notes: notes() };
    }
    function spotOf(i) { const p = i.mapToItem(null, i.width / 2, i.height / 2); return [p.x, p.y]; }
    function notes() {
        const out = {};
        for (let g = 0; g < groups.count; g++) { const it = groups.itemAt(g); for (let i = 0; i < (it?.cards.count ?? 0); i++) { const c = it.cards.itemAt(i); if (c) out[c.modelData.now.summary] = spotOf(c); } if (it?.more.visible) out["more " + it.modelData] = spotOf(it.more); }
        return out;
    }

    Item {
        id: body
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Left || e.key === Qt.Key_PageUp) root.go(root.month - 1);
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_PageDown) root.go(root.month + 1);
            else if (e.key === Qt.Key_Home) root.go(0);
        }
        Txt { id: heading; x: root.pad; y: 14; width: parent.width - 2 * x - since.width - 8; size: 15; font.weight: Font.DemiBold; text: Qt.formatDate(root.told, "dddd, d MMMM") }
        Txt { id: since; anchors.right: parent.right; anchors.rightMargin: root.pad; anchors.baseline: heading.baseline; dim: true; text: root.when(root.told) }
        Txt {
            id: title
            x: root.pad; anchors.verticalCenter: later.verticalCenter
            text: Qt.formatDate(root.first(root.month), "MMMM yyyy")
            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.go(0) }
        }
        Btn { id: later; y: heading.y + heading.height + 6; anchors.right: parent.right; anchors.rightMargin: root.pad - 4; icon: "go-next-symbolic"; onClicked: root.go(root.month + 1) }
        Btn { y: later.y; anchors.right: later.left; anchors.rightMargin: 6; icon: "go-previous-symbolic"; onClicked: root.go(root.month - 1) }
        Row {
            id: names
            x: root.pad; y: later.y + later.height + 8
            Repeater { model: 7; Txt { required property int index; width: root.cell; horizontalAlignment: Text.AlignHCenter; dim: true; size: 11; text: Qt.formatDate(root.day(0, index), "ddd") } }
        }
        Item {
            id: view
            property real rolled: 0
            x: root.pad; y: names.y + names.height + 6
            width: root.page; height: root.row * 6
            clip: true
            Rectangle { x: root.blob.x - root.at * root.page; y: root.blob.y; width: root.blob.width; height: root.blob.height; radius: Math.min(width, height) / 2; color: Config.v.blobColor }
            Repeater {
                model: 3
                Item {
                    id: leaf
                    required property int index
                    readonly property int m: Math.round(root.at) + index - 1
                    x: (m - root.at) * root.page
                    visible: Math.abs(x) < root.page
                    Repeater {
                        model: 42
                        Txt {
                            required property int index
                            readonly property date day: root.day(leaf.m, index)
                            readonly property bool now: leaf.m === 0 && index === root.home
                            x: index % 7 * root.cell; y: Math.floor(index / 7) * root.row
                            width: root.cell; height: root.row
                            horizontalAlignment: Text.AlignHCenter
                            size: 13; text: day.getDate()
                            font.features: ({ tnum: 1 }); font.bold: now
                            color: now ? Tint.accent : Config.v.textColor
                            opacity: day.getMonth() === root.first(leaf.m).getMonth() ? 1 : 0.35
                        }
                    }
                }
            }
            HoverHandler { id: hover }
            MouseArea {
                anchors.fill: parent
                onClicked: { const n = root.told, f = root.first(root.month); if (root.pointed >= 0 && n.getMonth() !== f.getMonth()) root.go(root.month + (n > f ? 1 : -1)); }
                onWheel: e => { view.rolled -= (e.angleDelta.y || e.angleDelta.x) / 120; const by = Math.trunc(view.rolled); if (by) { view.rolled -= by; root.go(root.month + by); } }
            }
            DragHandler {
                id: drag
                target: null
                yAxis.enabled: false
                onActiveChanged: {
                    if (active) { root.speed = 0; root.grabbed = root.pos.x; root.grabbedX = centroid.scenePressPosition.x; root.moving = true; }
                    else root.go(Math.min(Math.max(Math.round(root.at + root.speed * 0.2), root.month - 1), root.month + 1));
                }
            }
        }
    }

    // The timer
    Item {
        id: timer
        x: root.pad; y: view.y + view.height + 8
        width: root.page; height: 38
        readonly property int minutes: Config.v.timerMinutes
        function change(by) { Config.set("timerMinutes", by > 0 ? (minutes < 5 ? minutes + 1 : Math.floor(minutes / 5) * 5 + 5) : minutes <= 5 ? minutes - 1 : Math.ceil(minutes / 5) * 5 - 5); }
        Rectangle { width: parent.width; height: 1; color: Config.v.cardColor }
        MouseArea {
            property real rolled: 0
            anchors.fill: parent
            onWheel: e => { rolled += (e.angleDelta.y || e.angleDelta.x) / 120; const by = Math.trunc(rolled); if (by && !Countdown.on) { rolled -= by; timer.change(by); } }
        }
        Glyph { id: bell; y: 15; size: 16; source: "chronometer-symbolic" }
        Txt { x: 24; anchors.verticalCenter: bell.verticalCenter; size: Countdown.on ? 15 : 13; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }); opacity: Countdown.resting ? 0.5 : 1; text: Countdown.on ? Countdown.text : timer.minutes + " min" }
        Row {
            anchors.right: parent.right; anchors.rightMargin: -4; y: 8
            spacing: 6
            Btn { visible: !Countdown.on; text: "\u2212"; onClicked: timer.change(-1) }
            Btn { visible: !Countdown.on; text: "+"; onClicked: timer.change(1) }
            Btn { visible: Countdown.on; text: Countdown.resting ? "Go on" : "Pause"; onClicked: Countdown.pause() }
            Btn { id: starter; text: Countdown.on ? "Stop" : "Start"; onClicked: if (Countdown.on) Countdown.stop(); else Countdown.start(timer.minutes * 60) }
        }
    }

    behind: Rectangle {
        id: pile
        // Away from the bar, or where there is more room
        readonly property bool above: root.edge === "bottom" || root.edge !== "top" && root.card.y + root.card.height / 2 > root.height / 2
        readonly property real room: root.upright ? (above ? root.card.y : root.height - root.card.y - root.card.height) - 18 : root.height - root.card.gap - root.card.height - 18
        readonly property real full: Math.max(Math.min(list.y + (Notices.history.length ? list.contentHeight + 12 : 46), room), 60)
        readonly property Springy size: Springy { from: 60; to: pile.full; period: 42; damping: 0.85; enabled: Config.v.animations && root.rise.value > 0.9 }
        readonly property real out: root.rise.value
        readonly property real haze: Math.min(Math.max(1 - out, 0), 1)
        readonly property real tucked: root.card.height - 28
        visible: Config.v.notices && out > 0.01
        width: root.card.width
        height: { const h = size.value; return h > tucked ? tucked + (h - tucked) * Math.min(out, 1) : h; }
        y: { const from = above ? 14 : root.card.height - height - 14, to = above ? -height - 10 : root.card.height + 10; return from + (to - from) * out; }
        scale: 1 - 0.1 * haze
        opacity: Math.min(out * 4, 1)
        radius: Config.v.panelCorner
        color: Qt.alpha(Config.v.panelColor, Config.v.panelOpacity)
        border.width: Config.v.borderWidth
        border.color: Config.v.borderColor
        layer.enabled: haze > 0.005
        layer.effect: MultiEffect { blurEnabled: true; blurMax: 48; blur: pile.haze }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Txt { x: root.pad; anchors.verticalCenter: clearing.verticalCenter; size: 15; font.weight: Font.DemiBold; text: "Notifications" }
        Btn { id: clearing; y: 10; anchors.right: parent.right; anchors.rightMargin: root.pad - 4; text: "Clear"; usable: Notices.history.length > 0; onClicked: Notices.clear() }
        Btn { id: quieting; y: 10; anchors.right: clearing.left; anchors.rightMargin: 6; icon: Config.v.noticeQuiet ? "notifications-disabled-symbolic" : "notifications-symbolic"; on: Config.v.noticeQuiet; onClicked: Config.set("noticeQuiet", !Config.v.noticeQuiet) }
        Txt { visible: !Notices.history.length; anchors.horizontalCenter: parent.horizontalCenter; y: list.y + 6; dim: true; text: Config.v.noticeQuiet ? "Nothing new. Do not disturb is on." : "Nothing new" }
        Flickable {
            id: list
            x: 10; y: 48; width: parent.width - 20; height: parent.height - y - 12
            clip: true
            contentHeight: groupsColumn.height
            boundsBehavior: contentHeight > height ? Flickable.DragAndOvershootBounds : Flickable.StopAtBounds
            Column {
                id: groupsColumn
                width: parent.width
                spacing: 10
                move: Transition { enabled: Config.v.animations; NumberAnimation { property: "y"; duration: 220; easing.type: Easing.OutCubic } }
                Repeater {
                    id: groups
                    model: ScriptModel { values: [...new Set(Notices.history.map(e => e.key))] }
                    Column {
                        id: group
                        required property string modelData
                        readonly property var all: Notices.history.filter(e => e.key === modelData)
                        readonly property alias cards: cards
                        readonly property alias more: more
                        property bool unfolded: false
                        width: groupsColumn.width
                        spacing: 4
                        move: groupsColumn.move
                        Item {
                            width: parent.width; height: 22
                            Picture { x: 6; anchors.verticalCenter: parent.verticalCenter; size: 16; source: Notices.icon(group.all[0]?.now) }
                            Txt { x: 28; width: parent.width - 34; anchors.verticalCenter: parent.verticalCenter; dim: true; size: 11; text: (group.all[0]?.now?.appName || group.modelData) + (group.all.length > 1 ? "  " + group.all.length : "") }
                        }
                        Repeater {
                            id: cards
                            model: ScriptModel { values: group.unfolded ? group.all : group.all.slice(0, 1) }
                            Rectangle {
                                id: note
                                required property var modelData
                                readonly property var n: modelData?.now ?? null
                                readonly property var buttons: Array.from(n?.actions ?? []).filter(a => a.identifier !== "default" && a.text)
                                property bool whole: false
                                property real slid: swipe.active ? swipe.activeTranslation.x : 0
                                Behavior on slid { enabled: Config.v.animations && !swipe.active; SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.3 } }
                                width: group.width; height: words.height + 20
                                radius: 14
                                color: area.containsMouse ? Qt.lighter(Config.v.cardColor, 1.2) : Config.v.cardColor
                                opacity: 1 - Math.min(Math.abs(slid) / width, 1)
                                transform: Translate { x: note.slid }
                                DragHandler {
                                    id: swipe
                                    target: null
                                    yAxis.enabled: false
                                    property real went: 0
                                    onActiveTranslationChanged: if (active) went = activeTranslation.x
                                    onActiveChanged: if (active) went = 0; else if (Math.abs(went) > 90) Notices.remove(note.modelData)
                                }
                                MouseArea {
                                    id: area
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                                    onClicked: e => {
                                        if (e.button === Qt.MiddleButton) { Notices.remove(note.modelData); return; }
                                        // Right shows all of a long one, and so does left when there is no app to go to
                                        const all = note.modelData, opens = Array.from(note.n?.actions ?? []).some(a => a.identifier === "default");
                                        if (e.button === Qt.RightButton || !note.n || !Notices.visit(note.n)) { note.whole = !note.whole; return; }
                                        Ui.sheet = "";
                                        if (!opens) Notices.remove(all);
                                    }
                                    NoticeIcon { x: 10; y: 10; size: 30; notice: note.n }
                                    Txt { id: ago; visible: !cross.visible; anchors.right: parent.right; anchors.rightMargin: 12; y: 10; dim: true; size: 11
                                        text: { const m = Math.floor((clock.date.getTime() - (note.modelData?.at ?? 0)) / 60000); return m < 1 ? "now" : m < 60 ? m + "m" : m < 1440 ? Math.floor(m / 60) + "h" : Math.floor(m / 1440) + "d"; } }
                                    Glyph { id: cross; visible: area.containsMouse || crossArea.containsMouse; anchors.right: parent.right; anchors.rightMargin: 10; y: 9; size: 16; source: "window-close-symbolic"
                                        MouseArea { id: crossArea; anchors.fill: parent; anchors.margins: -7; hoverEnabled: true; onClicked: Notices.remove(note.modelData) } }
                                    Column {
                                        id: words
                                        x: 50; y: 10; width: parent.width - 62; spacing: 2
                                        Txt { width: parent.width - 34; text: Notices.plain(note.n?.summary); size: 13; font.weight: Font.DemiBold; color: note.n?.urgency === 2 ? Config.v.warnColor : Config.v.textColor }
                                        Txt { width: parent.width; text: Notices.plain(note.n?.body); visible: text !== ""; wrapMode: Text.Wrap; maximumLineCount: note.whole ? 20 : 2 }
                                        Flow {
                                            width: parent.width; visible: note.buttons.length > 0; topPadding: 5; spacing: 6
                                            Repeater { model: note.buttons; Btn { required property var modelData; color: Qt.lighter(Config.v.cardColor, 1.5); text: modelData.text.slice(0, 40); onClicked: modelData.invoke() } }
                                        }
                                    }
                                }
                            }
                        }
                        Txt {
                            id: more
                            visible: group.all.length > 1
                            x: 12; dim: !moreArea.containsMouse; size: 11
                            text: group.unfolded ? "Show less" : group.all.length - 1 + " more"
                            MouseArea { id: moreArea; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: group.unfolded = !group.unfolded }
                        }
                    }
                }
            }
        }
    }
}
