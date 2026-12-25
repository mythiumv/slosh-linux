import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui

// Emoji, put into the app you were in
Sheet {
    id: root
    name: "emoji"
    typing: true
    // Staying open, the popup never has the keyboard: KWin only hands it back when what holds
    // it goes away. So something invisible holds it, and is gone for the moment of a paste.
    readonly property bool stays: Config.v.emojiStay && Config.v.autoPaste
    clearBar: stays
    property bool taking: false
    PanelWindow {
        screen: root.screen
        visible: root.open && root.stays && !root.taking
        implicitWidth: 1; implicitHeight: 1
        anchors { top: true; left: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.namespace: "slosh-keys"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Item { focus: true; anchors.fill: parent; Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Escape && !root.face?.toned) Ui.sheet = ""; else root.face?.key(e, true); } }
    }
    readonly property var groups: [[0, "Recent", "clock-symbolic"], [1, "Smileys", "smiley-symbolic"], [2, "People", "system-users-symbolic"], [4, "Animals and nature", "animal-symbolic"], [5, "Food and drink", "food-symbolic"],
        [6, "Travel and places", "globe-symbolic"], [7, "Activities", "activities-symbolic"], [8, "Objects", "help-hint-symbolic"], [9, "Symbols", "symbols-symbolic"], [10, "Flags", "flag-symbolic"]]
    readonly property real cell: Math.round(Config.v.emojiSize * 1.5)
    readonly property int columns: Config.v.emojiColumns
    readonly property real gridWide: columns * cell
    wide: Math.max(gridWide, groups.length * 30) + 24
    tall: Config.v.emojiRows * cell + 136
    property int group: 1               // The place in groups
    readonly property var face: loader.item
    function look() {
        return { open: open, loaded: Emoji.list.length, group: groups[group][1], query: face?.query ?? "", found: face?.found.length ?? 0, index: face?.index ?? -1, now: face?.now ?? "", first: face ? face.found.slice(0, 40).map(e => face.textOf(e)) : [],
            tones: face?.toned?.[4].length ?? -1, tone: face?.toneNow ?? "", recent: Emoji.recent, given: given, kept: !!face, spot: face?.spot() ?? null, taking: taking, wide: wide, tall: tall };
    }
    function act(what, value) { return null; }

    onOpened: {
        stay.stop(); stay.past = false; waiting = []; taking = false;
        group = Emoji.recent.length && Config.v.emojiRecent ? 0 : 1;
        loader.active = true;
        face?.start();
    }
    Connections { target: Emoji; function onGone() { loader.active = false; } }

    // Picking. The keyboard must be back with the app before anything can be pasted.
    // To stay open, the popup only lets go of the keyboard for a moment.
    property var given: []              // For tests
    property var waiting: []
    function give(text) {
        if (!text) return;
        Emoji.used(text);
        if (stays) {
            waiting = waiting.concat([text]);
            // Lets go once you pause, or a quick second Enter would end up in the app
            if (!taking) { stay.interval = 280; stay.restart(); }
            return;
        }
        if (!Config.v.emojiStay) Ui.sheet = "";
        hand(text);
    }
    function hand(text) { if (Quickshell.env("SLOSH_TEST") === "1") given = given.concat([text]); Paste.text(text); }
    Timer {
        id: stay
        property bool past: false
        onTriggered: {
            if (root.open && Paste.job) { interval = 40; start(); return; }       // Until the paste has gone through
            if (root.open && past) { past = false; interval = 150; start(); return; }     // and the app has read it
            if (!root.open || !root.waiting.length) { root.taking = false; return; }
            root.taking = true;
            root.hand(root.waiting.join(""));       // Several quick picks go in at once
            root.waiting = [];
            past = true;
            interval = 40;
            start();
        }
    }

    Loader {
        id: loader
        anchors.fill: parent
        active: false
        sourceComponent: Item {
            id: face
            readonly property alias query: field.text
            property var toned: null            // The one whose skin tones are shown
            property int toneIndex: 0
            readonly property var toneList: toned ? [toned[0]].concat(toned[4]) : []
            readonly property string toneNow: toneList[toneIndex] ?? ""
            readonly property bool recents: !query.trim() && root.groups[root.group][0] === 0
            // Recent ones are a snapshot, so nothing moves away under the mouse
            property var past: []
            readonly property var found: {
                if (!Emoji.list.length) return [];
                if (query.trim()) return Emoji.find(query.trim());
                if (recents) return past.length ? past.concat(Emoji.list) : [];      // All others follow, so the arrows always lead on
                const g = root.groups[root.group][0];
                return Emoji.list.filter(e => e[2] === g);
            }
            readonly property alias index: grid.currentIndex
            readonly property string now: found[index] ? textOf(found[index]) : ""
            function textOf(e) { return e[5] ? e[5] : Emoji.shown(e); }
            function remember() { past = Emoji.recent.map(t => { const e = Emoji.entry(t); return e ? e.concat(t) : null; }).filter(e => e).slice(0, Config.v.emojiRecent); }
            function start(again) {
                toned = null;
                rest = Qt.point(-1, -1);
                field.forceActiveFocus();
                if (again) return;
                field.text = "";
                remember();
                rewind();
            }
            function rewind() { blob.enabled = false; grid.currentIndex = 0; grid.positionViewAtBeginning(); blob.enabled = true; }
            // For tests: the middle of the current one and of the first group, on the screen
            function spot() { const i = grid.currentItem, p = i?.mapToItem(null, i.width / 2, i.height / 2), g = tabs.mapToItem(null, 0, 15); return [p?.x ?? 0, p?.y ?? 0, g.x, g.y, tabs.step]; }
            Component.onCompleted: start()
            Connections { target: Emoji; function onListChanged() { face.remember(); face.rewind(); } }
            Connections { target: root; function onGroupChanged() { if (face.recents) face.remember(); face.rewind(); } }
            function turn(by) { field.text = ""; toned = null; root.group = (root.group + by + root.groups.length) % root.groups.length; }
            // Things that open or scroll under a resting mouse are not pointed at
            property point rest: Qt.point(-1, -1)
            function pointed(area, x, y) {
                const p = area.mapToItem(null, x, y), first = rest.x < 0, moved = Math.abs(p.x - rest.x) + Math.abs(p.y - rest.y) > 2;
                if (first || moved) rest = p;
                return !first && moved;
            }
            function askTone(i) {
                const e = found[i];
                if (!e || !e[4].length) return;
                grid.currentIndex = i;
                toned = e;
                toneIndex = Math.max(toneList.indexOf(textOf(e)), 0);
            }
            function pickTone(i) { const e = toned, t = toneList[i]; toned = null; if (!t) return; Emoji.setTone(e, t); root.give(t); }

            // Returns whether it was used. `write` also types it into the search bar.
            function key(e, write) {
                const ctrl = e.modifiers & Qt.ControlModifier, enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter;
                if (face.toned) {
                    const wide = tones.columns, last = face.toneList.length - 1;
                    const by = ({ [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -wide, [Qt.Key_Down]: wide })[e.key];
                    if (by) { const to = face.toneIndex + by; if (to >= 0 && to <= last) face.toneIndex = to; }
                    else if (enter) face.pickTone(face.toneIndex);
                    else face.toned = null;
                    return true;
                }
                const page = Math.max(Math.floor(grid.height / root.cell), 1) * root.columns, last = grid.count - 1;
                const go = to => { if (last >= 0) grid.currentIndex = Math.max(0, Math.min(to, last)); };
                if (e.key === Qt.Key_Right) go(grid.currentIndex + 1);
                else if (e.key === Qt.Key_Left) go(grid.currentIndex - 1);
                else if (e.key === Qt.Key_Down) { if (grid.currentIndex + root.columns <= last) go(grid.currentIndex + root.columns); else if (Math.floor(grid.currentIndex / root.columns) < Math.floor(last / root.columns)) go(last); }
                else if (e.key === Qt.Key_Up) { if (grid.currentIndex >= root.columns) go(grid.currentIndex - root.columns); }
                else if (e.key === Qt.Key_PageDown) go(grid.currentIndex + page);
                else if (e.key === Qt.Key_PageUp) go(grid.currentIndex - page);
                else if (e.key === Qt.Key_Home) go(0);
                else if (e.key === Qt.Key_End) go(last);
                else if (e.key === Qt.Key_Tab) face.turn(1);
                else if (e.key === Qt.Key_Backtab) face.turn(-1);
                else if (enter) root.give(face.now);
                else if (e.key === Qt.Key_Menu || ctrl && e.key === Qt.Key_T) face.askTone(grid.currentIndex);
                else if (e.key === Qt.Key_Delete && face.recents && grid.currentIndex < face.past.length) { const i = grid.currentIndex; Emoji.forget(face.now); face.remember(); go(i); }
                else if (ctrl && e.key === Qt.Key_C && face.now && !field.selectedText) { Emoji.used(face.now); Paste.keep(face.now); Ui.sheet = ""; }
                else if (!write) return false;
                else if (e.key === Qt.Key_Backspace) field.text = ctrl ? "" : field.text.slice(0, -1);
                else if (!ctrl && e.text >= " " && e.text !== "\x7f") field.text += e.text;
                return true;
            }
            Rectangle {
                id: search
                x: 12; y: 12
                width: parent.width - 24; height: 38; radius: 19
                color: Config.v.cardColor
                Glyph { x: 13; anchors.verticalCenter: parent.verticalCenter; source: "search-symbolic"; size: 16 }
                TextInput {
                    id: field
                    x: 38; width: parent.width - 52
                    anchors.verticalCenter: parent.verticalCenter
                    color: Config.v.textColor
                    selectionColor: Config.v.blobColor
                    font.family: Config.v.font || Qt.application.font.family
                    font.pixelSize: 14
                    clip: true
                    onTextChanged: { face.toned = null; face.rewind(); }
                    Keys.onPressed: e => { e.accepted = face.key(e, false); }
                    Txt { visible: !parent.text; dim: true; size: 14; text: "Search emoji"; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle { visible: root.stays; x: field.contentWidth; width: 1; height: parent.height; color: Config.v.textColor }
                }
            }
            // The groups, with the blob on the open one
            Item {
                id: tabs
                readonly property real step: width / root.groups.length
                x: 12; y: 58
                width: parent.width - 24; height: 30
                Marker { id: along; visible: false; enabled: root.open; at: root.group * tabs.step; size: tabs.step }
                Rectangle { visible: !field.text.trim(); x: along.y; width: along.height; height: 30; radius: 15; color: Config.v.cardColor }
                Repeater {
                    model: root.groups
                    Item {
                        id: tab
                        required property var modelData
                        required property int index
                        x: index * tabs.step; width: tabs.step; height: 30
                        Glyph { anchors.centerIn: parent; size: 16; source: tab.modelData[2]; opacity: root.group === tab.index && !field.text.trim() || over.containsMouse ? 1 : 0.55 }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { field.text = ""; face.toned = null; root.group = tab.index; field.forceActiveFocus(); } }
                    }
                }
            }
            Txt {
                anchors.centerIn: grid; width: grid.width - 24
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; elide: Text.ElideNone
                visible: !grid.count && (Emoji.there || Emoji.problem !== "")
                dim: true; text: Emoji.problem || (face.recents ? "Emoji you use show up here" : "Nothing found")
            }
            GridView {
                id: grid
                x: Math.round((parent.width - width) / 2); y: 94
                width: root.gridWide; height: Math.min(Config.v.emojiRows * root.cell, parent.height - y - 38)
                cellWidth: root.cell; cellHeight: root.cell
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: face.found.length
                reuseItems: true
                cacheBuffer: root.cell * 2
                keyNavigationEnabled: false
                highlightFollowsCurrentItem: false
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
                // The blob: its edges arrive one after the other, both ways
                Item {
                    id: blob
                    parent: grid.contentItem
                    z: -1
                    property bool enabled: true
                    readonly property bool moves: enabled && root.open
                    Marker { id: across; visible: false; enabled: blob.moves; at: grid.currentIndex % root.columns * root.cell; size: root.cell }
                    Marker { id: down; visible: false; enabled: blob.moves; at: Math.floor(grid.currentIndex / root.columns) * root.cell; size: root.cell }
                    Rectangle {
                        visible: grid.count > 0
                        x: across.y + 2; y: down.y + 2
                        width: across.height - 4; height: down.height - 4
                        radius: Math.min(width, height) * 0.32
                        color: Config.v.cardColor
                    }
                }
                delegate: Item {
                    id: one
                    required property int index
                    readonly property var entry: face.found[index] ?? null
                    width: root.cell; height: root.cell
                    Text {
                        anchors.centerIn: parent
                        text: one.entry ? face.textOf(one.entry) : ""
                        font.family: "emoji"; font.pixelSize: Config.v.emojiSize
                        textFormat: Text.PlainText
                        scale: area.pressed ? 0.86 : 1
                    }
                    Rectangle {         // Has skin tones
                        visible: (one.entry?.[4].length ?? 0) > 0
                        x: parent.width - 9; y: parent.height - 9
                        width: 3; height: 3; radius: 1.5; color: Config.v.dimColor
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onPositionChanged: e => { if (face.pointed(area, e.x, e.y) && !face.toned) grid.currentIndex = one.index; }
                        onClicked: e => { if (e.button === Qt.RightButton) face.askTone(one.index); else if (one.entry) root.give(face.textOf(one.entry)); }
                    }
                }
            }
            Text { id: big; x: 18; anchors.verticalCenter: words.verticalCenter; text: face.now; font.family: "emoji"; font.pixelSize: 20; textFormat: Text.PlainText }
            Txt {
                id: words
                x: big.text ? 50 : 18; y: parent.height - 34; height: 24
                width: parent.width - x - 14 - (hint.visible ? hint.width + 8 : 0)
                text: face.found[face.index]?.[1] ?? ""
            }
            Txt { id: hint; anchors.right: parent.right; anchors.rightMargin: 18; y: words.y; height: 24; dim: true; size: 11; visible: (face.found[face.index]?.[4].length ?? 0) > 0; text: "Ctrl+T skin tone" }

            // Skin tones of one emoji
            MouseArea { anchors.fill: parent; visible: !!face.toned; acceptedButtons: Qt.AllButtons; onPressed: face.toned = null; onWheel: {} }
            Rectangle {
                id: tones
                readonly property int columns: Math.min(face.toneList.length > 6 ? 7 : 6, Math.floor((face.width - 24) / root.cell))
                readonly property int lines: Math.ceil(face.toneList.length / columns)
                readonly property var spot: face.toned && grid.currentItem ? grid.currentItem.mapToItem(face, 0, 0) : Qt.point(0, 0)
                visible: !!face.toned
                width: columns * root.cell + 12; height: Math.min(lines * root.cell + 12, face.height - 16)
                x: Math.max(8, Math.min(spot.x + root.cell / 2 - width / 2, face.width - width - 8))
                y: spot.y - height - 2 > 8 ? spot.y - height - 2 : Math.min(spot.y + root.cell + 2, face.height - height - 8)
                radius: Math.max(Config.v.panelCorner - 6, 6)
                color: Qt.lighter(Config.v.cardColor, 1.25)
                border.width: 1; border.color: Qt.lighter(Config.v.cardColor, 1.7)
                Flickable {
                    anchors.fill: parent; anchors.margins: 6
                    contentHeight: tones.lines * root.cell
                    clip: contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds
                    Repeater {
                        model: face.toneList
                        Item {
                            id: tone
                            required property string modelData
                            required property int index
                            x: index % tones.columns * root.cell; y: Math.floor(index / tones.columns) * root.cell
                            width: root.cell; height: root.cell
                            Rectangle { visible: face.toneIndex === tone.index; anchors.fill: parent; anchors.margins: 2; radius: width * 0.32; color: Qt.lighter(Config.v.cardColor, 1.9) }
                            Text { anchors.centerIn: parent; text: tone.modelData; font.family: "emoji"; font.pixelSize: Config.v.emojiSize; textFormat: Text.PlainText }
                            MouseArea { id: on; anchors.fill: parent; hoverEnabled: true; onPositionChanged: e => { if (face.pointed(on, e.x, e.y)) face.toneIndex = tone.index; } onClicked: face.pickTone(tone.index) }
                        }
                    }
                }
            }
        }
    }
}
