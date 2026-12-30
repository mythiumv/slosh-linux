import QtQuick
import QtQuick.Shapes
import QtQuick.Dialogs
import Quickshell
import qs.core
import qs.services
import qs.ui
import "../core/lab.js" as L
import "../core/schema.js" as Schema

Column {
    id: root
    width: parent?.width ?? 0
    spacing: 12
    bottomPadding: 6
    // The cards of the Sound tab are there for each app too
    readonly property bool each: Ui.tab === "each"
    readonly property var mine: each ? Devices.sounds[Lab.picked] ?? null : null
    readonly property var sound: mine && Lab.soundOf(Lab.picked) || Lab.general
    readonly property bool sounding: Ui.tab === "sound" || !!mine?.on
    onSoundChanged: root.loud()
    function loud() { Lab.general.plain = false; for (const k of Lab.known) { const s = Lab.soundOf(k); if (s) s.plain = false; } }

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

    // A curve over the board it lies on
    component Curve: Shape {
        id: curve
        property var points: []
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(Tint.accent, 0.55); strokeWidth: 2; fillColor: "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathPolyline { path: curve.points }
        }
    }
    // Names to pick from, that can be deleted, and a field to add one
    component Shelf: Flow {
        id: shelf
        property var names: []
        property string now
        property string hint
        property bool none: false
        signal pick(string name)
        signal remove(string name)
        signal add(string name)
        width: parent?.width ?? 0; spacing: 6
        Btn { visible: shelf.none; text: "None"; on: !shelf.now; onClicked: shelf.pick("") }
        Repeater {
            model: shelf.names
            Row {
                required property string modelData
                spacing: 2
                Btn { text: parent.modelData; on: shelf.now === parent.modelData; onClicked: shelf.pick(parent.modelData) }
                Btn { icon: "edit-delete-symbolic"; onClicked: shelf.remove(parent.modelData) }
            }
        }
        Field { id: name; visible: shelf.hint !== ""; width: 150; hint: shelf.hint; live: true; input.onAccepted: keep.clicked() }
        Btn { id: keep; visible: shelf.hint !== ""; text: "Save"; icon: "document-save-symbolic"; usable: name.input.text.trim() !== ""; onClicked: if (usable) { shelf.add(name.input.text); name.input.text = ""; } }
    }
    Component.onDestruction: root.loud()

    Item {
        width: parent.width; height: 32
        Row {
            spacing: 6
            Repeater { model: Schema.tabs; Btn { required property var modelData; text: modelData[1]; on: Ui.tab === modelData[0]; onClicked: Ui.tab = modelData[0] } }
        }
        Row {       // With and without all of it
            visible: root.sound.active && (!root.each || root.sounding)
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Txt { anchors.verticalCenter: parent.verticalCenter; dim: root.sound.plain; text: root.sound.plain ? "Plain sound" : "With effects" }
            Toggle { on: !root.sound.plain; onToggled: on => root.sound.plain = !on }
        }
    }
    Txt { visible: !Lab.there || Lab.problem !== ""; width: parent.width; wrapMode: Text.WordWrap; color: Config.v.warnColor; text: Lab.there ? Lab.problem : "Needs PipeWire with its tools, and setpriv" }

    Card {
        visible: root.each
        title: "App sounds"
        note: "Pick an app to give it a sound of its own. It then plays with that instead of the one under Sound. Your headphone profile and Sound Boost stay for all"
        Flow {
            width: parent.width; spacing: 6
            Repeater {
                id: owners
                // Those that have one stay in the list while they are silent
                model: ScriptModel {
                    objectProp: "key"
                    values: Audio.apps.map(a => ({ key: a.key, name: a.name })).concat(Lab.owners.filter(k => !Audio.apps.some(a => a.key === k)).map(k => ({ key: k, name: Devices.sounds[k].name })))
                }
                Btn { required property var modelData; text: modelData.name; icon: Devices.sounds[modelData.key]?.on ? "audio-volume-high-symbolic" : ""; on: Lab.picked === modelData.key; onClicked: Lab.picked = modelData.key }
            }
        }
        Txt { visible: !owners.count; dim: true; text: "Play something in an app and it shows up here" }
        Item {
            id: switchRow
            readonly property string name: Devices.sounds[Lab.picked]?.name ?? Audio.apps.find(a => a.key === Lab.picked)?.name ?? ""
            visible: name !== ""
            width: parent.width; height: 38
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 110
                Txt { width: parent.width; size: 13; text: "A sound of its own for " + switchRow.name }
                Txt { width: parent.width; dim: true; size: 11; text: root.mine ? root.mine.on ? "Everything below is only for this app" : "Off. What you had set is kept" : "Starts out neutral" }
            }
            Btn { visible: !!root.mine; anchors.right: parent.right; anchors.rightMargin: 60; anchors.verticalCenter: parent.verticalCenter; icon: "edit-delete-symbolic"; onClicked: Devices.setSound(Lab.picked, null) }
            Toggle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; on: !!root.mine?.on; onToggled: on => Lab.own(Lab.picked, switchRow.name, on) }
        }
    }
    Card {
        visible: root.sounding
        title: "Equalizer"
        note: (root.each ? "" : "For everything you hear. ") + "Drag or scroll a band, double click puts it back to 0"
        switched: true
        on: root.sound.v.eqOn
        onToggled: on => root.sound.set("eqOn", on)
        Item {
            id: board
            width: parent.width; height: 190
            opacity: root.sound.v.eqOn ? 1 : 0.55
            readonly property real upper: 18
            readonly property real long: height - upper - 20
            readonly property real cell: width / root.sound.freqs.length
            readonly property real range: root.sound.v.eqRange
            function yOf(db) { return upper + long / 2 - Math.max(-1, Math.min(db / range, 1)) * (long / 2 - 8); }
            Repeater {      // Lines for the most, none and the least
                model: [1, 0, -1]
                Rectangle { required property int modelData; y: board.yOf(modelData * board.range); width: board.width; height: 1; color: Qt.alpha(Config.v.textColor, modelData ? 0.05 : 0.14) }
            }
            Curve {         // What the bands add up to, as strong as Strength says
                points: {
                    const out = [], f = root.sound.freqs, n = f.length, steps = Math.max(60, n * 6), all = root.sound.gains.map((g, k) => ({ label: "bq_peaking", freq: f[k], q: root.sound.v.eqWidth, gain: L.cap(g * L.curve(L.held(Schema.byKey.strength, root.sound.v))) }));
                    // Between two bands it moves from one frequency to the other
                    for (let i = 0; i <= steps; i++) {
                        const at = i / steps * n - 0.5, k = Math.max(0, Math.min(Math.floor(at), n - 2));
                        const hz = n < 2 ? f[0] * Math.pow(4, at) : f[k] * Math.pow(f[k + 1] / f[k], at - k);
                        out.push(Qt.point(i / steps * board.width, board.yOf(L.bandsAt(Math.max(10, Math.min(hz, 22000)), all))));
                    }
                    return out;
                }
            }
            Repeater {
                model: root.sound.freqs.length
                Item {
                    id: band
                    required property int index
                    readonly property real db: root.sound.gains[index] ?? 0
                    readonly property real hz: root.sound.freqs[index] ?? 0
                    readonly property real knob: board.yOf(db)
                    x: index * board.cell; width: board.cell; height: board.height
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; size: root.sound.freqs.length > 14 ? 9 : 10; dim: !area.containsMouse; font.features: ({ tnum: 1 }); text: (band.db > 0 ? "+" : "") + Math.round(band.db * 10) / 10 }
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
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; dim: true; size: root.sound.freqs.length > 14 ? 9 : 10; text: band.hz >= 1000 ? Math.round(band.hz / 100) / 10 + "k" : Math.round(band.hz) }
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
                        onDoubleClicked: root.sound.setBand(band.index, 0)
                        onWheel: e => { const d = e.angleDelta.y || e.angleDelta.x; if (d) root.sound.setBand(band.index, band.db + (d > 0 ? 0.5 : -0.5)); }
                        function put(y) { root.sound.setBand(band.index, (board.upper + board.long / 2 - y) / (board.long / 2 - 8) * board.range); }
                    }
                }
            }
        }
        Flow {
            width: parent.width; spacing: 6
            Repeater { model: Object.keys(L.presets); Btn { required property string modelData; text: modelData; on: root.sound.preset === modelData; onClicked: root.sound.use(modelData) } }
        }
        Shelf { names: Object.keys(Lab.presets); now: root.sound.preset; hint: "Name your preset"; onPick: n => root.sound.use(n); onRemove: n => Lab.forget(n); onAdd: n => root.sound.save(n) }
    }
    Card {
        visible: root.sounding
        title: "Tone"
        Repeater { model: ["bassBoost", "bass", "vocals", "treble", "strength"]; Tuner { required property string modelData; key: modelData; sound: root.sound } }
    }
    Card {
        visible: root.sounding
        title: "Effects"
        note: L.outAbout(root.sound.v.outFx)
        Flow {
            width: parent.width; spacing: 6
            Repeater { model: Schema.byKey.outFx.options; Btn { required property string modelData; text: modelData.charAt(0).toUpperCase() + modelData.slice(1); on: root.sound.v.outFx === modelData; onClicked: root.sound.set("outFx", modelData) } }
        }
        Repeater { model: ["distortion", "pitch", "echo", "reverb", "room", "damping"]; Tuner { required property string modelData; key: modelData; sound: root.sound } }
    }
    Card {
        visible: Ui.tab === "sound"
        title: "Sound Boost"
        note: "Lets the volume go up to 400%. It starts at the loudness you have, and a limiter keeps it from clipping"
        switched: true
        on: Config.v.boostOn
        onToggled: on => Audio.boost(on)
        Level { visible: Audio.ready; name: "Volume"; icon: Audio.icon; glyph: true; muted: Audio.muted; value: Audio.volume; most: Audio.top; onMoved: v => Audio.set(v); onMute: Audio.mute() }
    }
    Card {
        visible: root.sounding
        title: "Your sounds"
        note: "Everything on this page under one name, to come back to later"
        Shelf { names: Object.keys(Lab.labs); now: root.sound.lab; hint: "Name this sound"; onPick: n => root.sound.useLab(n); onRemove: n => Lab.forgetLab(n); onAdd: n => root.sound.saveLab(n) }
        Btn { text: "Everything back to neutral"; icon: "edit-undo-symbolic"; onClicked: root.sound.resetLab() }
    }

    Card {
        visible: Ui.tab === "headphones"
        title: Headphones.name || "No profile"
        note: Headphones.name && !Headphones.profile ? "Its file is gone. Pick it again below" : "A profile evens out how your headphones sound"
        Item {
            id: shape
            visible: !!Headphones.profile
            width: parent.width; height: 130
            function yOf(db) { return height / 2 - Math.max(-1, Math.min(db / 15, 1)) * (height / 2 - 4); }
            Rectangle { y: shape.yOf(0); width: parent.width; height: 1; color: Qt.alpha(Config.v.textColor, 0.14) }
            Repeater { model: [100, 1000, 10000]; Txt { required property int modelData; x: Math.log(modelData / 20) / Math.log(1000) * shape.width + 4; anchors.bottom: parent.bottom; dim: true; size: 10; text: modelData >= 1000 ? modelData / 1000 + "k" : modelData } }
            Curve { points: { const out = [], b = Headphones.profile?.bands ?? []; for (let i = 0; i <= 120; i++) out.push(Qt.point(i / 120 * shape.width, shape.yOf(L.bandsAt(20 * Math.pow(1000, i / 120), b)))); return out; } }
        }
        Txt { visible: !!Headphones.profile; dim: true; text: (Headphones.profile?.bands.length ?? 0) + " bands, " + Math.round((Headphones.profile?.preamp ?? 0) * 10) / 10 + " dB in front of them" }
        Shelf { none: true; names: Headphones.kept; now: Headphones.name; onPick: n => Headphones.use(n); onRemove: n => Headphones.forget(n) }
        Item {
            visible: Headphones.name !== "" && Audio.ready || Headphones.linked !== ""
            width: parent.width; height: 38
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 60
                Txt { width: parent.width; size: 13; text: "Always use " + (Headphones.linked && Headphones.linked !== Headphones.name ? Headphones.linked : "it") + " with " + (Audio.ready ? Audio.title(Audio.sink) : "this output") }
                Txt { width: parent.width; dim: true; size: 11; text: "Comes with this output and goes when you switch to another one" }
            }
            Toggle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; on: Headphones.linked !== ""; onToggled: on => Headphones.link(on) }
        }
    }
    Card {
        visible: Ui.tab === "headphones"
        title: "Find your headphones"
        note: "Profiles by the AutoEQ project of Jaakko Pasanen (MIT license), with who measured them behind the name. The list is loaded when you search, a profile when you pick it, and used ones stay on this computer"
        Field { width: parent.width; hint: "Brand and model"; live: true; onEdited: t => Headphones.words = t; Component.onDestruction: Headphones.words = "" }
        Txt { visible: text !== ""; width: parent.width; wrapMode: Text.WordWrap; color: Headphones.problem ? Config.v.warnColor : Config.v.textColor; dim: !Headphones.problem; text: Headphones.problem || (Headphones.busy ? "Loading" : Headphones.words.trim().length > 1 && Headphones.list && !Headphones.found.length ? "Nothing found" : "") }
        Column {
            width: parent.width
            visible: Headphones.found.length > 0
            Repeater {
                model: Headphones.found
                Rectangle {
                    id: hit
                    required property var modelData
                    width: parent.width; height: 34; radius: 17
                    color: over.containsMouse ? Config.v.cardColor : "transparent"
                    Txt { x: 14; width: parent.width * 0.6; anchors.verticalCenter: parent.verticalCenter; size: 13; text: hit.modelData.name }
                    Txt { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; dim: true; text: hit.modelData.by }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Headphones.pick(hit.modelData) }
                }
            }
        }
        Flow {
            width: parent.width; spacing: 6
            Btn { text: "Open a file"; icon: "document-open-symbolic"; onClicked: files.active = true }
            Txt { height: 30; verticalAlignment: Text.AlignVCenter; dim: true; text: "ParametricEQ or GraphicEQ, as AutoEQ and others write them" }
        }
        Loader {
            id: files
            active: false
            sourceComponent: FileDialog {
                title: "Headphone profile"
                nameFilters: ["Profiles (*.txt)", "All files (*)"]
                Component.onCompleted: open()
                onAccepted: { Headphones.take(selectedFile); Qt.callLater(() => files.active = false); }
                onRejected: Qt.callLater(() => files.active = false)
            }
        }
    }

    Card {
        visible: Ui.tab === "mic"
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
        visible: Ui.tab === "mic"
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
        visible: Ui.tab === "apps"
        title: "Apps"
        note: "Volume and output of each app. Only what goes to the default output passes through Audio Lab: an app with an output of its own plays without effects, unless it has a sound of its own under App sounds"
        Txt { visible: !Audio.apps.length; dim: true; text: "No app is playing anything right now" }
        Repeater {
            model: ScriptModel { values: Audio.apps; objectProp: "key" }
            Column {
                id: app
                required property var modelData
                readonly property string output: Audio.playing(modelData)
                width: parent.width
                spacing: 6
                bottomPadding: 8
                Level {
                    name: app.modelData.name
                    icon: app.modelData.icon
                    muted: Audio.appMuted(app.modelData)
                    value: Audio.appVolume(app.modelData); most: Config.v.volumeMax / 100
                    onMoved: v => Audio.setApp(app.modelData, v)
                    onMute: Audio.muteApp(app.modelData)
                }
                Flow {
                    x: 44; width: parent.width - 44; spacing: 6
                    Btn { text: "Default output"; on: !app.output; onClicked: Audio.route(app.modelData, "") }
                    Repeater { model: Audio.sinks; Btn { required property var modelData; text: Audio.title(modelData); on: app.output === modelData.name; onClicked: Audio.route(app.modelData, modelData.name) } }
                }
                Txt { x: 44; width: parent.width - 44; dim: true; size: 11; text: Audio.routeNote(app.output, !!Lab.places[app.modelData.key], app.output && !Devices.apps[app.modelData.key]) }
            }
        }
        Repeater {      // Silent ones with an output of their own
            model: Object.keys(Devices.apps).filter(k => !Audio.apps.some(a => a.key === k))
            Item {
                id: silent
                required property string modelData
                width: parent.width; height: 32
                Txt { x: 44; width: parent.width - 120; anchors.verticalCenter: parent.verticalCenter; dim: true; text: modelData + " is silent, and will play on " + Audio.outputName(Devices.apps[modelData] ?? "") }
                Btn { anchors.right: parent.right; icon: "edit-delete-symbolic"; onClicked: Devices.setApp(silent.modelData, "") }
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
        Txt { x: 44; width: parent.width - Math.min(340, parent.width - 130) - 54; anchors.verticalCenter: parent.verticalCenter; size: 13; dim: level.muted; text: level.name }
        Slide { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; opacity: level.muted ? 0.5 : 1; width: Math.min(340, parent.width - 130); step: 5; unit: "%"; to: Math.round(level.most * 100); value: level.value * 100; onMoved: v => level.moved(v / 100) }
    }
}
