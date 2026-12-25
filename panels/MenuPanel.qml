import QtQuick
import Quickshell
import qs.core
import qs.ui

// Right click menus: Slosh's own from Ui.menu, and those of tray icons
Sheet {
    id: root
    name: "menu"
    wide: 250
    tall: list.height + 16
    // Submenus open in place, with a way back
    property var path: []
    readonly property var handle: path.length ? path[path.length - 1] : Ui.trayMenu
    onOpened: { path = []; flick.contentY = 0; }
    // One for each level, as a menu nobody holds takes its submenus with it
    readonly property bool held: open || shown > 0.01
    component Level: QsMenuOpener { property int depth; menu: root.held ? root.path[depth] ?? null : null }
    QsMenuOpener { id: top; menu: root.held ? Ui.trayMenu : null }
    readonly property list<QtObject> levels: [Level { depth: 0 }, Level { depth: 1 }, Level { depth: 2 }, Level { depth: 3 }, Level { depth: 4 }, Level { depth: 5 }]
    readonly property var opener: path.length ? levels[path.length - 1] : top
    readonly property var rows: {
        if (!handle) return Ui.menu;
        const all = path.length ? [{ text: handle.text, icon: "go-previous-symbolic", back: true, run: () => {} }, {}] : [];
        let line = true;        // No lines at the ends or twice in a row
        for (const e of opener.children.values) {
            if (e.isSeparator) { if (!line) all.push({}); line = true; continue; }
            line = false;
            all.push({ entry: e });
        }
        while (all.length && !all[all.length - 1].entry && !all[all.length - 1].text) all.pop();
        return all;
    }
    function choose(row) {
        if (row.back) { path = path.slice(0, -1); return; }
        const e = row.entry;
        if (e?.hasChildren && path.length < levels.length) { path = path.concat([e]); flick.contentY = 0; return; }
        Ui.sheet = "";
        if (e) e.triggered(); else row.run();
    }
    Flickable {
        id: flick
        x: 8; y: 8
        width: parent.width - 16; height: parent.height - 16
        contentHeight: list.height
        clip: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: list
            width: parent.width
            Repeater {
                model: root.rows
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property var entry: modelData.entry ?? null
                    readonly property string words: entry ? entry.text : modelData.text ?? ""
                    readonly property bool line: !entry && !modelData.text
                    readonly property bool usable: entry ? entry.enabled : !line
                    readonly property bool boxed: !!entry && entry.buttonType !== QsMenuButtonType.None
                    readonly property bool ticked: boxed && entry.checkState !== Qt.Unchecked
                    readonly property bool danger: modelData.danger ?? false
                    width: list.width
                    height: line ? 9 : 32
                    radius: Math.max(Config.v.panelCorner - 8, 4)
                    color: usable && area.containsMouse ? (danger ? Qt.alpha(Config.v.warnColor, 0.2) : Config.v.cardColor) : "transparent"
                    opacity: usable || line ? 1 : 0.4
                    Rectangle { visible: parent.line; anchors.centerIn: parent; width: parent.width - 20; height: 1; color: Config.v.cardColor }
                    Glyph { visible: !parent.line && !row.boxed && source != ""; x: 10; anchors.verticalCenter: parent.verticalCenter; source: row.modelData.icon ?? ""; size: 16; color: row.danger && area.containsMouse ? Config.v.warnColor : Config.v.textColor }
                    Picture { visible: !!row.entry && !row.boxed && row.entry.icon !== ""; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 16; source: row.entry?.icon ?? "" }
                    Rectangle {     // A checkbox, or a round one for a choice
                        visible: row.boxed
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        width: 16; height: 16
                        radius: row.entry?.buttonType === QsMenuButtonType.RadioButton ? 8 : 5
                        color: row.ticked ? Config.v.textColor : "transparent"
                        border.width: 1.5; border.color: row.ticked ? Config.v.textColor : Config.v.dimColor
                        Glyph { visible: row.ticked && parent.radius !== 8; anchors.centerIn: parent; size: 12; source: row.entry?.checkState === Qt.PartiallyChecked ? "list-remove-symbolic" : "dialog-ok-symbolic"; color: Config.v.panelColor }
                        Rectangle { visible: row.ticked && parent.radius === 8; anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Config.v.panelColor }
                    }
                    readonly property real lead: root.handle && !root.rows.some(r => r.back || r.entry && (r.entry.icon !== "" || r.entry.buttonType !== QsMenuButtonType.None)) ? 14 : 36
                    Txt { visible: !parent.line; x: row.lead; width: parent.width - x - (more.visible ? 30 : 10); anchors.verticalCenter: parent.verticalCenter; text: row.words; color: row.danger && area.containsMouse ? Config.v.warnColor : Config.v.textColor }
                    Chevron { id: more; visible: row.entry?.hasChildren ?? false; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; size: 9; rotation: 90 }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        enabled: row.usable
                        hoverEnabled: true
                        onClicked: root.choose(row.modelData)
                    }
                }
            }
        }
    }
}
