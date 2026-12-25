import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

// Everything you copied. Type to search, Enter pastes, Delete forgets.
Sheet {
    id: root
    name: "clipboard"
    typing: true
    property string query: ""
    property int index: 0
    property bool sure: false
    property var rest: null         // Where the pointer was last
    // Rows that open or move under a pointer at rest are not pointed at
    function point(area, mouse, i) {
        const p = area.mapToItem(null, mouse.x, mouse.y);
        if (rest && (Math.abs(p.x - rest.x) > 0.5 || Math.abs(p.y - rest.y) > 0.5)) index = i;
        rest = p;
    }
    readonly property real line: 44
    readonly property real tallPicture: 96
    readonly property var found: open || shown > 0.01 ? Clips.found(query) : []
    readonly property string empty: Clips.problem || (!Clips.there ? "The history is turned off" : query ? "Nothing found" : "Nothing copied yet")
    // Heights are known up front, so only what can be seen has to exist
    readonly property var plan: {
        const tops = [];
        let y = 0;
        for (const e of found) { tops.push(y); y += e.kind === "image" ? tallPicture : line; }
        return { tops: tops, tall: y };
    }
    function high(i) { return found[i]?.kind === "image" ? tallPicture : line; }
    wide: Config.v.clipsWidth
    readonly property Springy room: Springy { to: Math.max(Math.min(root.plan.tall, Config.v.clipsRows * root.line), root.line); period: 38; damping: 0.9; enabled: Config.v.animations && root.shown > 0.9 }
    tall: 64 + room.value + (warning.visible ? warning.height + 8 : 0) + 48
    onOpened: { field.text = ""; query = ""; index = 0; sure = false; rest = null; flick.contentY = 0; field.forceActiveFocus(); }
    onQueryChanged: { index = 0; flick.contentY = 0; }
    onFoundChanged: if (index >= found.length) index = Math.max(found.length - 1, 0)

    function go(i) {
        if (!found.length) return;
        index = Math.max(0, Math.min(i, found.length - 1));
        sure = false;
        const top = plan.tops[index], bottom = top + high(index);
        if (top < flick.contentY) flick.contentY = top;
        else if (bottom > flick.contentY + flick.height) flick.contentY = bottom - flick.height;
    }
    function act(what, value) {
        if (what === "row") { const p = flick.contentItem.mapToItem(null, 0, plan.tops[value] ?? 0); return { x: p.x, y: p.y, w: flick.width, h: high(value) }; }
        if (what === "clear") { const p = clear.mapToItem(null, clear.width / 2, clear.height / 2); return { x: p.x, y: p.y }; }
        return null;
    }
    function look() { return { open: open, query: query, index: index, sure: sure, found: found.map(e => [e.kind, (e.text ?? "").slice(0, 60), e.pin]), warning: warning.visible ? warning.text : "", empty: found.length ? "" : empty, built: rows.count }; }

    Rectangle {
        id: search
        x: 12; y: 12
        width: parent.width - 24; height: 40; radius: 20
        color: Config.v.cardColor
        Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; source: "search-symbolic"; size: 16 }
        TextInput {
            id: field
            x: 40; width: parent.width - 56
            anchors.verticalCenter: parent.verticalCenter
            clip: true
            color: Config.v.textColor
            selectionColor: Config.v.blobColor
            font.family: Config.v.font || Qt.application.font.family
            font.pixelSize: 14
            onTextChanged: root.query = text
            Keys.onPressed: e => {
                const now = root.found[root.index], page = Math.max(Math.floor(flick.height / root.line) - 1, 1);
                e.accepted = true;
                if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) root.go(root.index + 1 < root.found.length ? root.index + 1 : 0);
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) root.go(root.index > 0 ? root.index - 1 : root.found.length - 1);
                else if (e.key === Qt.Key_PageDown) root.go(root.index + page);
                else if (e.key === Qt.Key_PageUp) root.go(root.index - page);
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) Clips.pick(now);
                // In the middle of what you typed, Delete is still for the text
                else if (e.key === Qt.Key_Delete && now && cursorPosition === text.length && !selectedText) Clips.remove(now);
                else if (e.key === Qt.Key_P && e.modifiers & Qt.ControlModifier && now) Clips.pin(now);
                else e.accepted = false;
            }
            Txt { visible: !parent.text; dim: true; size: 14; text: "Search the clipboard"; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Txt { visible: !root.found.length; x: 24; y: 60; width: parent.width - 48; height: root.line; dim: true; wrapMode: Text.WordWrap; text: root.empty }
    Flickable {
        id: flick
        x: 8; y: 60
        width: parent.width - 16; height: root.room.value
        contentHeight: root.plan.tall
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Marker {
            visible: root.found.length > 0
            enabled: root.open && root.shown > 0.9
            at: root.plan.tops[root.index] ?? 0
            size: root.high(root.index)
            width: flick.width
            radius: Math.max(Config.v.panelCorner - 8, 4)
        }
        Repeater {
            id: rows
            model: ScriptModel {
                objectProp: "id"
                values: root.found.filter((e, i) => root.plan.tops[i] < flick.contentY + flick.height + 100 && root.plan.tops[i] + root.high(i) > flick.contentY - 100)
            }
            Item {
                id: row
                required property var modelData
                readonly property int at: root.found.findIndex(e => e.id === modelData.id)
                readonly property var entry: root.found[at] ?? modelData
                readonly property bool current: root.index === at
                readonly property bool picture: entry.kind === "image"
                y: root.plan.tops[at] ?? 0
                width: flick.width; height: root.high(at)
                Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; visible: !row.picture; size: 16; opacity: 0.7; source: row.entry.kind === "files" ? "document-multiple-symbolic" : "edit-paste-symbolic" }
                Txt {
                    x: 42; width: tools.x - x - 8
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !row.picture
                    size: 13
                    text: (row.entry.text ?? "").trim().replace(/\s+/g, " ")
                }
                Image {
                    visible: row.picture
                    x: 14; anchors.verticalCenter: parent.verticalCenter
                    readonly property real part: Math.min((root.tallPicture - 16) / Math.max(row.entry.h ?? 1, 1), (flick.width - 170) / Math.max(row.entry.w ?? 1, 1), 1)
                    width: Math.max((row.entry.w ?? 0) * part, 4); height: Math.max((row.entry.h ?? 0) * part, 4)
                    source: row.picture && root.visible ? "file://" + Clips.folder + "/" + row.entry.id : ""
                    sourceSize: Qt.size(Math.ceil(width), Math.ceil(height))
                    asynchronous: true
                    cache: false
                }
                Txt { visible: row.picture; dim: true; size: 11; anchors.right: tools.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: row.entry.w + " x " + row.entry.h }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: m => root.point(this, m, row.at); onClicked: Clips.pick(row.entry) }
                Row {
                    id: tools
                    x: parent.width - width - 8
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !Clips.plasma
                    component Tool: Rectangle {
                        property string icon
                        property bool lit: false
                        signal clicked()
                        width: 28; height: 28; radius: 14
                        color: over.containsMouse ? Qt.lighter(Config.v.cardColor, 1.5) : "transparent"
                        Glyph { anchors.centerIn: parent; size: 15; source: parent.icon; opacity: parent.lit || over.containsMouse ? 1 : 0.6 }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onPositionChanged: m => root.point(this, m, row.at); onClicked: parent.clicked() }
                    }
                    Tool { icon: row.entry.pin ? "window-unpin-symbolic" : "window-pin-symbolic"; lit: row.entry.pin; opacity: row.current || row.entry.pin ? 1 : 0; onClicked: Clips.pin(row.entry) }
                    Tool { icon: "edit-delete-symbolic"; opacity: row.current ? 1 : 0; onClicked: Clips.remove(row.entry) }
                }
            }
        }
    }
    Txt {
        id: warning
        visible: Config.v.autoPaste && Paste.problem !== "" && root.found.length > 0
        x: 24; y: 60 + root.room.value + 8
        width: parent.width - 48
        wrapMode: Text.WordWrap
        color: Config.v.warnColor
        size: 11
        text: Paste.problem
    }
    Item {
        x: 12; width: parent.width - 24; height: 30
        y: parent.height - height - 10
        Txt { x: 12; anchors.verticalCenter: parent.verticalCenter; dim: true; size: 11; text: root.found.length ? Config.v.autoPaste && Paste.there ? "Enter pastes" : "Enter copies" : "" }
        Row {
            anchors.right: parent.right
            spacing: 6
            Btn { id: clear; text: root.sure ? "Really clear?" : "Clear all"; icon: "edit-clear-all-symbolic"; usable: Clips.entries.some(e => !e.pin); onClicked: { if (root.sure) { Clips.clear(); root.sure = false; } else root.sure = true; field.forceActiveFocus(); } }
            Btn { icon: "configure-symbolic"; onClicked: { Ui.sheet = ""; Ui.openSettings("clips"); } }
        }
    }
}
