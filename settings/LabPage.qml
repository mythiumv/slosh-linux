import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.core
import qs.services
import qs.ui
import "../core/lab.js" as L

Column {
    id: root
    width: parent?.width ?? 0
    spacing: 12
    bottomPadding: 6

    component Card: Rectangle {
        id: card
        property string title
        property string note
        property bool switched: false       // Has a switch of its own
        property bool on: false
        signal toggled(bool on)
        default property alias content: inside.data
        width: root.width
        height: inside.y + inside.height + 16
        radius: 20
        color: Qt.alpha(Config.v.cardColor, 0.5)
        Txt { id: head; x: 18; y: 14; size: 14; font.weight: Font.DemiBold; text: card.title }
        Txt { id: hint; x: 18; anchors.top: head.bottom; anchors.topMargin: 2; width: card.width - (card.switched ? 90 : 36); dim: true; wrapMode: Text.WordWrap; text: card.note; visible: text !== "" }
        Toggle { visible: card.switched; anchors.right: parent.right; anchors.rightMargin: 18; y: 16; on: card.on; onToggled: on => card.toggled(on) }
        Column { id: inside; x: 18; y: (hint.visible ? hint.y + hint.height : head.y + head.height) + 12; width: card.width - 36; spacing: 10 }
    }

    Txt { visible: !Lab.there || Lab.problem !== ""; width: parent.width; wrapMode: Text.WordWrap; color: Config.v.warnColor; text: Lab.there ? Lab.problem : "Needs PipeWire with its tools, and setpriv" }

    Card {
        title: "Equalizer"
        note: "For everything you hear. Drag or scroll a band, double click puts it back to 0"
        switched: true
        on: Config.v.eqOn
        onToggled: on => Config.set("eqOn", on)
        Item {
            id: board
            width: parent.width; height: 190
            opacity: Config.v.eqOn ? 1 : 0.55
            readonly property real upper: 18
            readonly property real long: height - upper - 20
            readonly property real cell: width / Lab.freqs.length
            readonly property real range: Config.v.eqRange
            function yOf(db) { return upper + long / 2 - Math.max(-1, Math.min(db / range, 1)) * (long / 2 - 8); }
            Repeater {      // Lines for the most, none and the least
                model: [1, 0, -1]
                Rectangle { required property int modelData; y: board.yOf(modelData * board.range); width: board.width; height: 1; color: Qt.alpha(Config.v.textColor, modelData ? 0.05 : 0.14) }
            }
            Shape {         // What the bands add up to
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.alpha(Tint.accent, 0.55); strokeWidth: 2; fillColor: "transparent"
                    capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                    PathPolyline {
                        path: {
                            const out = [], f = Lab.freqs, n = f.length, steps = Math.max(60, n * 6);
                            // Between two bands it moves from one frequency to the other
                            for (let i = 0; i <= steps; i++) {
                                const at = i / steps * n - 0.5, k = Math.max(0, Math.min(Math.floor(at), n - 2));
                                const hz = n < 2 ? f[0] * Math.pow(4, at) : f[k] * Math.pow(f[k + 1] / f[k], at - k);
                                out.push(Qt.point(i / steps * board.width, board.yOf(L.response(Math.max(10, Math.min(hz, 22000)), f, Lab.gains, Config.v.eqWidth))));
                            }
                            return out;
                        }
                    }
                }
            }
            Repeater {
                model: Lab.freqs.length
                Item {
                    id: band
                    required property int index
                    readonly property real db: Lab.gains[index] ?? 0
                    readonly property real hz: Lab.freqs[index] ?? 0
                    readonly property real knob: board.yOf(db)
                    x: index * board.cell; width: board.cell; height: board.height
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; size: Lab.freqs.length > 14 ? 9 : 10; dim: !area.containsMouse; font.features: ({ tnum: 1 }); text: (band.db > 0 ? "+" : "") + Math.round(band.db * 10) / 10 }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: board.upper; width: 4; height: board.long; radius: 2; color: Qt.lighter(Config.v.cardColor, 1.4) }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: Math.min(band.knob, board.yOf(0)); width: 4; height: Math.abs(band.knob - board.yOf(0)); radius: 2; color: Tint.accent }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: band.knob - height / 2
                        width: 16; height: 16; radius: 8
                        color: Tint.accent
                        border.width: 3; border.color: Config.v.panelColor
                        scale: area.pressed ? 1.25 : area.containsMouse ? 1.1 : 1
                        Behavior on scale { enabled: Config.v.animations; NumberAnimation { duration: 90 } }
                    }
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; dim: true; size: Lab.freqs.length > 14 ? 9 : 10; text: band.hz >= 1000 ? Math.round(band.hz / 100) / 10 + "k" : Math.round(band.hz) }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        property real grip: 0
                        property bool moved: false
                        // The knob keeps its distance to the pointer, so taking hold of it changes nothing
                        onPressed: e => { moved = false; grip = Math.abs(e.y - band.knob) < 12 ? e.y - band.knob : 0; if (!grip && Math.abs(e.y - band.knob) >= 12) put(e.y); }
                        onPositionChanged: e => { if (pressed) { moved = true; put(e.y - grip); } }
                        onDoubleClicked: Lab.setBand(band.index, 0)
                        onWheel: e => { const d = e.angleDelta.y || e.angleDelta.x; if (d) Lab.setBand(band.index, band.db + (d > 0 ? 0.5 : -0.5)); }
                        function put(y) { Lab.setBand(band.index, (board.upper + board.long / 2 - y) / (board.long / 2 - 8) * board.range); }
                    }
                }
            }
        }
        Flow {
            width: parent.width; spacing: 6
            Repeater { model: Object.keys(L.presets); Btn { required property string modelData; text: modelData; on: Lab.preset === modelData; onClicked: Lab.use(modelData) } }
        }
        Flow {
            width: parent.width; spacing: 6
            Repeater {
                model: Object.keys(Lab.own)
                Row {
                    required property string modelData
                    spacing: 2
                    Btn { text: parent.modelData; on: Lab.preset === parent.modelData; onClicked: Lab.use(parent.modelData) }
                    Btn { icon: "edit-delete-symbolic"; onClicked: Lab.forget(parent.modelData) }
                }
            }
            Field { id: name; width: 150; hint: "Name your preset"; live: true; input.onAccepted: keep.clicked() }
            Btn { id: keep; text: "Save"; icon: "document-save-symbolic"; usable: name.input.text.trim() !== ""; onClicked: if (Lab.save(name.input.text)) name.input.text = "" }
        }
    }

    Card {
        title: "Microphone"
        note: "Every app that listens to your microphone hears the effect. " + L.about(Config.v.micFx)
        Flow {
            width: parent.width; spacing: 6
            Repeater {
                model: ["none"].concat(Object.keys(L.effects), ["your own"])
                Btn { required property string modelData; text: modelData.charAt(0).toUpperCase() + modelData.slice(1); on: Config.v.micFx === modelData; onClicked: Config.set("micFx", modelData) }
            }
        }
        Level {
            visible: Audio.micReady
            name: "Volume"
            icon: Audio.micMuted ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic"
            glyph: true
            muted: Audio.micMuted
            value: Audio.mic; most: Audio.micTop
            onMoved: v => Audio.setMic(v)
            onMute: Audio.muteMic()
        }
        Item {
            width: parent.width; height: 34
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Txt { text: "Hear yourself"; size: 13 }
                Txt { dim: true; size: 11; text: "Use headphones, or it will howl. Stops when you leave this page" }
            }
            Toggle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; on: Lab.hearing; onToggled: on => Lab.hearing = on }
        }
    }

    Card {
        title: "Share sound into the microphone"
        note: Config.v.shareOn && !Lab.shared.length ? "Pick at least one app below" : "Others hear the apps you pick along with your voice"
        switched: true
        on: Config.v.shareOn
        onToggled: on => Config.set("shareOn", on)
        Txt { visible: !picks.count; dim: true; text: "No app is playing anything right now" }
        Flow {
            width: parent.width; spacing: 6
            visible: picks.count > 0
            Repeater {
                id: picks
                // Picked ones stay in the list while they are silent
                model: ScriptModel {
                    objectProp: "key"
                    values: Audio.apps.map(a => ({ key: a.key, name: a.name })).concat(Lab.shared.filter(k => !Audio.apps.some(a => a.key === k)).map(k => ({ key: k, name: k })))
                }
                Btn { required property var modelData; text: modelData.name; icon: Lab.shared.includes(modelData.key) ? "dialog-ok-symbolic" : "list-add-symbolic"; on: Lab.shared.includes(modelData.key); onClicked: Lab.toggleShared(modelData.key) }
            }
        }
    }

    Card {
        title: "App volumes"
        Txt { visible: !Audio.apps.length; dim: true; text: "No app is playing anything right now" }
        Repeater {
            model: ScriptModel { values: Audio.apps; objectProp: "key" }
            Level {
                required property var modelData
                name: modelData.name
                icon: modelData.icon
                muted: Audio.appMuted(modelData)
                value: Audio.appVolume(modelData); most: Config.v.volumeMax / 100
                onMoved: v => Audio.setApp(modelData, v)
                onMute: Audio.muteApp(modelData)
            }
        }
    }

    component Level: Item {
        id: level
        property string name
        property string icon
        property bool glyph: false
        property bool muted: false
        property real value: 0
        property real most: 1
        signal moved(real value)
        signal mute()
        width: parent?.width ?? 0
        height: 34
        Rectangle {
            id: face
            anchors.verticalCenter: parent.verticalCenter
            width: 32; height: 32; radius: 16
            color: over.containsMouse ? Qt.lighter(Config.v.cardColor, 1.35) : Config.v.cardColor
            Glyph { visible: level.glyph || level.muted; anchors.centerIn: parent; size: 16; source: level.glyph ? level.icon : "audio-volume-muted-symbolic" }
            Picture { visible: !level.glyph && !level.muted; anchors.centerIn: parent; size: 20; source: level.icon }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: level.mute() }
        }
        Txt { x: 44; width: parent.width - 350; anchors.verticalCenter: parent.verticalCenter; size: 13; dim: level.muted; text: level.name }
        Slide { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; opacity: level.muted ? 0.5 : 1; whole: true; unit: "%"; to: Math.round(level.most * 100); value: level.value * 100; onMoved: v => level.moved(v / 100) }
    }
}
