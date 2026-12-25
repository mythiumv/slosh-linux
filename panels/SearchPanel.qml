import QtQuick
import qs.core
import qs.services
import qs.ui

// Results, in Slosh's own look
Sheet {
    id: root
    name: "search"
    readonly property bool ownField: !Search.bars.includes(Ui.screen?.name ?? "")
    readonly property real rowHeight: 50
    typing: ownField
    // The bar keeps the mouse, so you can click inside the search bar
    clearBar: !ownField
    wide: Math.max(Config.v.searchWidth + Config.v.searchGrow, 420)
    tall: (ownField ? 64 : 0) + (Search.results.length ? Search.results.length * rowHeight : 44) + 16
    onOpened: if (ownField) field.input.forceActiveFocus()

    SearchBar {
        id: field
        visible: root.ownField
        x: 8; y: 8
        width: parent.width - 16; height: 56
        rest: width; wide: width
        active: root.open && root.ownField
        onClosed: Ui.sheet = ""
    }
    Item {
        y: root.ownField ? 72 : 8
        x: 8
        width: parent.width - 16
        height: parent.height - y - 8
        clip: true
        Txt { visible: !Search.results.length; x: 14; height: 44; dim: true; text: Search.q ? "Nothing found" : "Apps, files, settings, sums and the web" }
        Marker {
            visible: Search.results.length > 0
            enabled: root.open
            at: Search.index * root.rowHeight
            size: root.rowHeight
            width: parent.width
            radius: Math.max(Config.v.panelCorner - 8, 4)
        }
        Repeater {
            model: Search.results
            Item {
                id: row
                required property var modelData
                required property int index
                y: index * root.rowHeight
                width: parent.width; height: root.rowHeight
                Picture { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 28; visible: !!row.modelData.icon; source: row.modelData.icon ?? "" }
                Glyph { x: 16; anchors.verticalCenter: parent.verticalCenter; size: 20; visible: !row.modelData.icon; source: row.modelData.glyph ?? "" }
                Column {
                    x: 54; width: parent.width - 66
                    anchors.verticalCenter: parent.verticalCenter
                    Txt { width: parent.width; text: row.modelData.title; size: 13 }
                    Txt { width: parent.width; text: row.modelData.note; dim: true; size: 11 }
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: Search.index = row.index; onClicked: Search.choose(row.index) }
            }
        }
    }
}
