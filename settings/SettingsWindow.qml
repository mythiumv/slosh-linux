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
    Component.onCompleted: made = true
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
    readonly property var special: ({ layout: "LayoutPage", actions: "ActionsPage", custom: "CustomPage", lab: "LabPage", profiles: "ProfilesPage" })
    readonly property var rows: query
        ? Schema.S.filter(s => [s.label, s.hint, s.group, s.key].join(" ").toLowerCase().includes(query))
        : Schema.S.filter(s => s.section === Ui.page && !s.drawn)

    Item {
        id: side
        readonly property real rows: root.own ? 100 : 104
        y: 0
        width: 200; height: parent.height
        Txt { visible: !root.own; x: 24; y: 20; text: "Slosh"; size: 22; font.weight: Font.Bold }
        Field { id: find; x: 14; y: root.own ? 56 : 60; width: 172; hint: "Search settings"; live: true }
        // The pages, and the blob resting on the open one
        Flickable {
            id: menu
            y: side.rows; width: parent.width; height: parent.height - y - 60
            contentHeight: Schema.sections.length * 36
            clip: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            Marker {
                id: marker
                at: Math.max(Schema.sections.findIndex(s => s[0] === Ui.page), 0) * 36
                visible: !root.query
                x: 14; width: 172; radius: 17
            }
            Repeater {
                model: Schema.sections
                Item {
                    required property var modelData
                    required property int index
                    x: 14; y: index * 36; width: 172; height: 34
                    Txt { x: 14; anchors.verticalCenter: parent.verticalCenter; size: 13; text: parent.modelData[1]; dim: Ui.page !== parent.modelData[0] && !area.containsMouse }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { find.input.text = ""; Ui.page = parent.modelData[0]; } }
                }
            }
        }
        Btn { x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; text: "Undo"; icon: "edit-undo-symbolic"; usable: Config.canUndo; onClicked: Config.undo() }
    }
    Flickable {
        id: scroll
        x: 216; y: root.top
        width: parent.width - 232; height: parent.height - y - (root.own ? 8 : 0)
        contentHeight: page.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Connections { target: Ui; function onPageChanged() { scroll.contentY = 0; } }
        Column {
            id: page
            y: root.own ? 8 : 22
            width: parent.width - 12
            spacing: 4
            Txt { visible: Config.problem !== ""; width: parent.width; wrapMode: Text.WordWrap; color: Config.v.warnColor; text: Config.problem }
            Txt { size: 18; font.weight: Font.DemiBold; bottomPadding: 8; text: root.query ? root.rows.length + " found" : Schema.sections.find(s => s[0] === Ui.page)?.[1] ?? "" }
            Presets { visible: !root.query && Ui.page === "look"; all: Schema.themes }
            Presets { visible: !root.query && Ui.page === "motion"; all: Schema.motionPresets }
            Loader {
                width: parent.width
                active: !root.query && Ui.page in root.special
                visible: active
                source: active ? root.special[Ui.page] + ".qml" : ""
            }
            Repeater {
                model: root.rows
                Column {
                    required property var modelData
                    required property int index
                    readonly property bool first: index === 0 || root.rows[index - 1]?.group !== modelData.group
                    width: page.width
                    Txt { visible: parent.first; topPadding: 16; bottomPadding: 2; dim: true; font.weight: Font.DemiBold; text: parent.modelData.group }
                    SettingRow { spec: parent.modelData }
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
