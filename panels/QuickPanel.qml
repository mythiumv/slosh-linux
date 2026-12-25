import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

// Quick settings. The plus button turns on editing: add, remove, drag to reorder.
Sheet {
    id: root
    name: "quick"
    property bool editing: false
    property bool unfolded: false       // The list of sound outputs
    property string picking: ""         // The app whose output is being chosen
    readonly property real gap: 8
    readonly property real pad: 12
    readonly property real room: wide - 2 * pad
    readonly property int columns: Config.v.quickColumns
    property var order: Quick.shown
    property string carried: ""
    readonly property alias body: body
    readonly property var mixer: Config.v.quickMixer ? Audio.apps : []
    readonly property real outputs: Audio.sinks.length > 1 ? Audio.sinks.length * 32 + 6 : 0
    readonly property real choices: mixer.some(a => a.key === picking) ? (Audio.sinks.length + 1) * 32 + 6 : 0
    // Where everything goes: { id: { x, y, w, h } } and the height of it all
    readonly property var plan: {
        const spots = {}, cell = (room - gap * (columns - 1)) / columns;
        let column = 0, y = 0;
        for (const id of order) {
            const s = Quick.items[id];
            if (!s) continue;
            if (s.slider) {
                if (column) { y += 54 + gap; column = 0; }
                const more = id === "volume" && !editing ? (unfolded ? outputs : 0) + mixer.length * 48 + choices : 0;
                spots[id] = { x: 0, y: y, w: room, h: 42 + more };
                y += 42 + more + gap;
            } else {
                spots[id] = { x: column * (cell + gap), y: y, w: cell, h: 54 };
                if (++column === columns) { column = 0; y += 54 + gap; }
            }
        }
        return { spots: spots, tall: y + (column ? 54 + gap : 0) };
    }
    readonly property Springy size: Springy { to: root.plan.tall + (root.editing ? extra.height + 14 : 0); period: 38; damping: 0.9; enabled: Config.v.animations && root.shown > 0.9 }
    wide: Config.v.quickWidth
    tall: size.value + 2 * pad + 32
    onOpenChanged: if (!open) { editing = false; unfolded = false; picking = ""; drop(); }
    Connections { target: Quick; function onShownChanged() { if (!root.carried) root.order = Quick.shown; } }

    function drag(id, x, y) {       // The middle of what is being dragged
        for (const other of order) {
            const s = plan.spots[other];
            if (other === id || !s || x < s.x || x > s.x + s.w || y < s.y || y > s.y + s.h) continue;
            const next = order.filter(i => i !== id);
            next.splice(order.indexOf(other), 0, id);
            order = next;
            return;
        }
    }
    function drop() {
        if (!carried) return;
        carried = "";
        if (order.join() !== Quick.shown.join()) Quick.arrange(order);
    }

    component Output: Rectangle {
        property bool now: false
        property string text
        signal clicked()
        width: parent?.width ?? 0; height: 32; radius: 16
        color: pick.containsMouse ? Config.v.cardColor : "transparent"
        Rectangle { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: Tint.accent; visible: parent.now }
        Txt { x: 36; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; text: parent.text; dim: !parent.now }
        MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; onClicked: parent.clicked() }
    }
    Item {
        id: body
        x: root.pad; y: root.pad
        width: root.room
        height: root.size.value
        clip: root.size.frames.running && !root.carried
        Repeater {
            model: ScriptModel { values: root.order }
            Item {
                id: cell
                required property string modelData
                readonly property var spec: Quick.items[modelData] ?? ({})
                readonly property var spot: root.plan.spots[modelData] ?? ({ x: 0, y: 0, w: 0, h: 0 })
                readonly property bool lifted: root.carried === modelData
                readonly property Springy sx: Springy { to: cell.spot.x; period: 40; damping: 0.75; enabled: Config.v.animations && root.shown > 0.9 }
                readonly property Springy sy: Springy { to: cell.spot.y; period: 40; damping: 0.75; enabled: Config.v.animations && root.shown > 0.9 }
                property real atX: 0
                property real atY: 0
                x: lifted ? atX : sx.value
                y: lifted ? atY : sy.value
                z: lifted ? 2 : sx.frames.running || sy.frames.running ? 1 : 0
                width: spot.w; height: spot.h
                scale: size.value
                readonly property Springy size: Springy { to: cell.lifted ? 1.05 : root.editing ? 0.97 : 1; from: root.shown > 0.9 ? 0.6 : to; enabled: Config.v.animations }
                QuickTile { visible: !cell.spec.slider; anchors.fill: parent; spec: cell.spec }
                Fader { id: fader; visible: !!cell.spec.slider; width: parent.width - (chooser.visible ? 50 : 0); height: 42; spec: cell.spec }
                Rectangle {     // Unfolds the outputs
                    id: chooser
                    visible: !!cell.spec.list && !root.editing
                    anchors.right: parent.right
                    width: 42; height: 42; radius: 21
                    color: over.containsMouse ? Qt.lighter(Config.v.cardColor, 1.3) : Config.v.cardColor
                    Chevron { anchors.centerIn: parent; size: 11; rotation: root.unfolded ? 0 : 180; Behavior on rotation { enabled: Config.v.animations; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.unfolded = !root.unfolded }
                }
                Column {        // Each app's own volume
                    visible: !root.editing && cell.modelData === "volume"
                    y: 48 + (root.unfolded ? root.outputs : 0); width: parent.width
                    spacing: 6
                    Repeater {
                        model: ScriptModel { values: cell.modelData === "volume" ? root.mixer : []; objectProp: "key" }
                        Column {
                            id: app
                            required property var modelData
                            readonly property string output: Devices.apps[modelData.key] ?? ""
                            readonly property bool picked: root.picking === modelData.key
                            width: parent.width
                            Fader {
                                width: parent.width - 50; height: 42
                                spec: ({ name: app.modelData.name, icon: Audio.appMuted(app.modelData) ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic", off: Audio.appMuted(app.modelData),
                                    value: Audio.appVolume(app.modelData) * 100 / Config.v.volumeMax, text: Quick.percent(Audio.appVolume(app.modelData)),
                                    slide: v => Audio.setApp(app.modelData, v * Config.v.volumeMax / 100), press: () => Audio.muteApp(app.modelData), more: () => Quick.lab("apps") })
                                Rectangle {     // Where it plays. Filled when that is not the default output.
                                    x: parent.width + 8; width: 42; height: 42; radius: 21
                                    color: app.output ? Tint.accent : where.containsMouse || app.picked ? Qt.lighter(Config.v.cardColor, 1.3) : Config.v.cardColor
                                    Glyph { anchors.centerIn: parent; size: 18; source: "audio-speakers-symbolic"; color: app.output && Tint.accent.hslLightness > 0.55 ? "#111111" : app.output ? "#ffffff" : Config.v.textColor }
                                    MouseArea { id: where; anchors.fill: parent; hoverEnabled: true; onClicked: root.picking = app.picked ? "" : app.modelData.key }
                                }
                            }
                            Item { width: 1; height: 6; visible: app.picked }
                            Repeater {
                                model: app.picked ? [null].concat(Audio.sinks) : []
                                Output {
                                    required property var modelData
                                    now: app.output === (modelData?.name ?? "")
                                    text: (modelData ? Audio.title(modelData) : "Default output") + (Lab.active ? modelData ? ", without effects" : ", with effects" : "")
                                    onClicked: Audio.route(app.modelData, modelData?.name ?? "")
                                }
                            }
                        }
                    }
                }
                Column {
                    visible: chooser.visible && root.unfolded
                    y: 48; width: parent.width
                    Repeater {
                        model: cell.modelData === "volume" && Audio.sinks.length > 1 ? Audio.sinks : []
                        Output {
                            required property var modelData
                            now: modelData === Audio.sink
                            text: Audio.title(modelData)
                            onClicked: Audio.choose(modelData)
                        }
                    }
                }
                MouseArea {     // Takes over while editing
                    anchors.fill: parent
                    enabled: root.editing
                    visible: enabled
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point grip
                    onPressed: e => { const p = mapToItem(body, e.x, e.y); grip = Qt.point(p.x - cell.x, p.y - cell.y); }
                    onPositionChanged: e => {
                        const p = mapToItem(body, e.x, e.y), x = p.x - grip.x, y = p.y - grip.y;
                        if (!cell.lifted && Math.abs(x - cell.x) + Math.abs(y - cell.y) < 6) return;
                        cell.atX = x; cell.atY = y;
                        root.carried = cell.modelData;
                        root.drag(cell.modelData, p.x, p.y);
                    }
                    onReleased: { if (cell.lifted) { cell.sx.start(cell.atX); cell.sy.start(cell.atY); } root.drop(); }
                    onCanceled: root.drop()
                }
                Rectangle {
                    visible: root.editing
                    x: parent.width - 18; y: -4
                    width: 22; height: 22; radius: 11
                    color: cross.containsMouse ? Config.v.warnColor : Qt.lighter(Config.v.cardColor, 2)
                    border.width: 2; border.color: Config.v.panelColor
                    Rectangle { anchors.centerIn: parent; width: 8; height: 2; radius: 1; color: "#ffffff" }
                    MouseArea { id: cross; anchors.fill: parent; hoverEnabled: true; onClicked: Quick.remove(cell.modelData) }
                }
            }
        }
        Column {
            id: extra
            visible: root.editing
            y: root.plan.tall + 4
            width: parent.width
            spacing: 8
            Txt { dim: true; text: Quick.spare.length ? "Add" : "Everything is added" }
            Flow {
                width: parent.width; spacing: 6
                Repeater { model: root.editing ? Quick.spare : []; Btn { required property string modelData; text: Quick.items[modelData]?.name ?? ""; icon: "list-add-symbolic"; onClicked: Quick.add(modelData) } }
            }
        }
    }
    Item {
        x: root.pad; width: root.room; height: 28
        y: parent.height - height - 10
        Txt { x: 6; anchors.verticalCenter: parent.verticalCenter; dim: true; text: root.editing ? "Drag to reorder" : "" }
        Row {
            anchors.right: parent.right
            spacing: 6
            Btn { icon: "configure-symbolic"; onClicked: { Ui.sheet = ""; Ui.openSettings("quick"); } }
            Btn { icon: root.editing ? "dialog-ok-symbolic" : "list-add-symbolic"; on: root.editing; onClicked: root.editing = !root.editing }
        }
    }
}
