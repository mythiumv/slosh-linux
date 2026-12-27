import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import "../core/schema.js" as Schema

FloatingWindow {
    id: root
    title: "Slosh settings"
    implicitWidth: 980
    implicitHeight: 700
    minimumSize: Qt.size(760, 560)
    readonly property bool own: Config.v.ownTitlebar
    readonly property real top: own ? 48 : 0
    readonly property bool leftButtons: Config.v.titleButtons === "left"
    color: "transparent"
    onVisibleChanged: if (!visible) Ui.settings = false
    // Without a frame Plasma leaves out its titlebar
    function frame() {
        const w = frameless.Window.window;
        if (w) w.flags = own ? Qt.Window | Qt.FramelessWindowHint : Qt.Window;
    }
    // Plasma only looks at this when a window opens. It also "changes" while this one is made.
    property bool made: false
    Component.onCompleted: { made = true; keep(true); }
    onOwnChanged: if (made) Ui.reopen()

    Rectangle {
        id: frameless
        anchors.fill: parent
        color: Config.v.panelColor
        radius: root.own && !root.maximized && !root.fullscreen ? Math.min(Config.v.panelCorner, 18) : 0
        border.width: radius > 0 ? 1 : 0
        border.color: Config.v.cardColor
        Window.onWindowChanged: root.frame()
    }
    readonly property alias marker: marker
    readonly property string query: find.input.text.trim().toLowerCase()
    readonly property var special: ({ layout: "LayoutPage", actions: "ActionsPage", custom: "CustomPage", lab: "LabPage", walls: "WallsPage", profiles: "ProfilesPage" })
    onQueryChanged: scroll.contentY = 0
    // What the open page shows, or what was found
    readonly property var found: query ? Schema.find(query) : []
    readonly property var groups: {
        const at = query ? found.map(s => [s.section, s.group]) : Schema.groups(Ui.page).filter(g => Ui.page !== "lab" || Schema.tabs.find(t => t[0] === Ui.tab)[2].includes(g)).map(g => [Ui.page, g]), seen = {};
        return at.map(a => ({ id: a.join("/"), section: a[0], group: a[1] })).filter(g => seen[g.id] ? false : seen[g.id] = true);
    }
    property var open: ({})         // Groups whose More is open
    property var kept: ({})         // Rows that stay until the page changes, so none leaves while you use it
    function changedOnes() { return Schema.S.filter(s => s.section === Ui.page && Config.v[s.key] !== s.def).map(s => s.key).concat(Ui.wanted || []); }
    function keep(fresh) {
        const now = changedOnes(), next = fresh ? {} : Object.assign({}, kept);
        if (!fresh && now.every(k => kept[k])) return;
        for (const k of now) next[k] = true;
        kept = next;
    }
    function turn(id) { open = Object.assign({}, open, { [id]: !open[id] }); keep(true); }
    Connections {
        target: Ui
        function onPageChanged() { scroll.contentY = 0; root.open = {}; root.keep(true); }
        function onWantedChanged() { if (Ui.wanted) { root.keep(); reach.restart(); } }
    }
    Connections { target: Config; function onVChanged() { root.keep(); } }
    // Scrolls to the setting a search led to, once its page is laid out
    Timer {
        id: reach
        interval: 60
        running: Ui.wanted !== ""
        onTriggered: {
            for (let i = 0; i < cards.count; i++) {
                const row = cards.itemAt(i)?.row(Ui.wanted);
                if (row) scroll.contentY = Math.max(0, Math.min(row.mapToItem(page, 0, 0).y - scroll.height / 3, scroll.contentHeight - scroll.height));
            }
        }
    }
    function look() {
        return { page: Ui.page, query: query, scroll: scroll.contentY, blob: [marker.at, marker.size], groups: groups.map((g, i) => { const c = cards.itemAt(i); return { id: g.id, title: c?.title, hidden: c?.hidden, height: c?.height,
            rows: (c?.rows ?? []).map(s => { const r = c.row(s.key), p = r?.mapToItem(null, 0, 0); return { key: s.key, y: p?.y, dim: r?.idle }; }) }; }) };
    }
    function act(what, value) {
        if (what === "find") find.input.text = value;
        else if (what === "scroll") scroll.contentY = Math.min(+value, scroll.contentHeight - scroll.height);
        else if (what === "turn") cards.itemAt(groups.findIndex(g => g.id === value)).turn();
        else if (what === "follow") cards.itemAt(groups.findIndex(g => g.id === value)).follow();
    }

    Item {
        id: side
        readonly property real rows: root.own ? 102 : 106
        readonly property int category: Schema.categories.findIndex(c => c[2].includes(Ui.page))
        // Only the open category shows its pages, and pushes the ones below it down
        function under(i) { return i === category && Schema.categories[i][2].length > 1 ? Schema.categories[i][2].length * 34 + 6 : 0; }
        function placeOf(i) { let y = i * 40; for (let k = 0; k < i; k++) y += under(k); return y; }
        // Where the blob is: on the row you point at, or else on the open page. A page of -1 is the category itself.
        property var over: null
        readonly property var spot: {
            const pages = Schema.categories[category][2];
            if (over && (over.page < 0 || over.category === category)) return over;
            return { category: category, page: pages.length > 1 ? pages.indexOf(Ui.page) : -1 };
        }
        width: 212; height: parent.height
        Txt { visible: !root.own; x: 24; y: 20; text: "Slosh"; size: 22; font.weight: Font.Bold }
        Field { id: find; x: 14; y: root.own ? 56 : 60; width: 184; hint: "Search settings"; live: true }
        // The categories, and the blob
        Flickable {
            id: menu
            y: side.rows; width: parent.width; height: parent.height - y - 60
            contentHeight: side.placeOf(Schema.categories.length)
            clip: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            HoverHandler { onHoveredChanged: if (!hovered) side.over = null }
            Marker {
                id: marker
                at: side.placeOf(side.spot.category) + (side.spot.page < 0 ? 0 : 40 + side.spot.page * 34)
                size: side.spot.page < 0 ? 36 : 32
                visible: !root.query || side.over !== null
                color: Config.v.blobColor
                x: 14; width: 184; radius: Math.min(height / 2, 18)
            }
            Repeater {
                model: Schema.categories
                Item {
                    id: cat
                    required property var modelData
                    required property int index
                    readonly property bool here: index === side.category
                    readonly property bool many: modelData[2].length > 1
                    x: 14; y: side.placeOf(index); width: 184; height: 36
                    Behavior on y { enabled: Config.v.animations; SpringAnimation { spring: 7; damping: 0.5; epsilon: 0.5 } }
                    Glyph { x: 13; size: 16; source: cat.modelData[1]; opacity: cat.here || area.containsMouse ? 1 : 0.6; anchors.verticalCenter: parent.verticalCenter }
                    Txt { x: 40; width: 120; anchors.verticalCenter: parent.verticalCenter; size: 13; font.weight: cat.here ? Font.DemiBold : Font.Normal; text: cat.modelData[0]; dim: !cat.here && !area.containsMouse }
                    Glyph { visible: cat.many; anchors.right: parent.right; anchors.rightMargin: 12; size: 12; opacity: 0.5; source: "go-next-symbolic"; rotation: cat.here ? 90 : 0; anchors.verticalCenter: parent.verticalCenter
                        Behavior on rotation { enabled: Config.v.animations; NumberAnimation { duration: 140 } } }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onEntered: side.over = { category: cat.index, page: -1 }; onClicked: { side.over = null; find.input.text = ""; if (!cat.here) Ui.openSettings(cat.modelData[2][0]); } }
                    Repeater {
                        model: cat.many ? cat.modelData[2] : []
                        Item {
                            id: entry
                            required property string modelData
                            required property int index
                            y: 40 + index * 34; width: 184; height: 32
                            opacity: cat.here ? 1 : 0
                            visible: opacity > 0
                            Behavior on opacity { enabled: Config.v.animations; NumberAnimation { duration: cat.here ? 160 : 60 } }
                            Txt { x: 40; width: 140; anchors.verticalCenter: parent.verticalCenter; size: 13; text: Schema.name(entry.modelData); dim: (Ui.page !== entry.modelData || root.query !== "") && !spot.containsMouse }
                            MouseArea { id: spot; anchors.fill: parent; enabled: cat.here; hoverEnabled: true; onEntered: side.over = { category: cat.index, page: entry.index }; onClicked: { find.input.text = ""; Ui.openSettings(entry.modelData); } }
                        }
                    }
                }
            }
        }
        Btn { x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; text: "Undo"; icon: "edit-undo-symbolic"; usable: Config.canUndo; onClicked: Config.undo() }
    }
    Flickable {
        id: scroll
        x: 228; y: root.top
        width: parent.width - 244; height: parent.height - y - (root.own ? 8 : 0)
        contentHeight: page.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: page
            y: root.own ? 8 : 22
            width: parent.width - 12
            spacing: 12
            Txt { visible: Config.problem !== ""; width: parent.width; wrapMode: Text.WordWrap; color: Config.v.warnColor; text: Config.problem }
            Txt { size: 18; font.weight: Font.DemiBold; text: root.query ? root.found.length + " found" : Schema.name(Ui.page) }
            // Pages by name, as some have no plain settings to find
            Flow {
                width: parent.width; spacing: 6
                visible: root.query !== "" && named.count > 0
                Repeater {
                    id: named
                    model: root.query ? Schema.sections.filter(s => (Schema.category(s[0])[0] + " " + s[1]).toLowerCase().includes(root.query)) : []
                    Btn { required property var modelData; text: Schema.path(modelData[0]); icon: "go-next-symbolic"; onClicked: { find.input.text = ""; Ui.openSettings(modelData[0]); } }
                }
            }
            Presets { visible: !root.query && Ui.page === "look"; all: Schema.themes }
            Presets { visible: !root.query && Ui.page === "motion"; all: Schema.motionPresets }
            Loader {
                width: parent.width
                active: !root.query && Ui.page in root.special
                visible: active
                source: active ? root.special[Ui.page] + ".qml" : ""
            }
            Repeater {
                id: cards
                model: ScriptModel { objectProp: "id"; values: root.groups }
                Group {
                    required property var modelData
                    readonly property var every: Schema.rows(modelData.section, modelData.group, Config.v, true, root.kept)
                    // Nothing in it works yet, such as your own effect while another one is chosen
                    visible: rows.length > 0 || hidden > 0
                    title: root.query ? Schema.path(modelData.section, modelData.group) : modelData.group
                    link: root.query !== ""
                    open: !root.query && !!root.open[modelData.id]
                    rows: root.query ? root.found.filter(s => s.section === modelData.section && s.group === modelData.group)
                        : open ? every : Schema.rows(modelData.section, modelData.group, Config.v, false, root.kept)
                    hidden: root.query ? 0 : every.length - rows.length
                    onTurn: root.turn(modelData.id)
                    onFollow: { const g = modelData, key = rows[0].drawn ? "" : rows[0].key; find.input.text = ""; if (g.section === "lab") Ui.tab = Schema.tabs.find(t => t[2].includes(g.group))[0]; Ui.openSettings(g.section, key); }
                }
            }
        }
    }
    // Titlebar: drag to move, double click to maximize
    Item {
        visible: root.own
        width: parent.width; height: root.top
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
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
            Txt { text: "Slosh"; size: 16; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            x: root.leftButtons ? 12 : parent.width - width - 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            layoutDirection: root.leftButtons ? Qt.RightToLeft : Qt.LeftToRight
            WindowButton { icon: "window-minimize-symbolic"; onClicked: root.minimized = true }
            WindowButton { icon: root.maximized ? "window-restore-symbolic" : "window-maximize-symbolic"; onClicked: root.maximized = !root.maximized }
            WindowButton { icon: "window-close-symbolic"; onClicked: Ui.settings = false }
        }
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
    component Presets: Flow {
        id: presets
        property var all: ({})
        width: page.width
        spacing: 6
        Repeater { model: Object.keys(presets.all); Btn { required property string modelData; text: modelData; onClicked: Config.preset(presets.all, modelData) } }
    }
}
