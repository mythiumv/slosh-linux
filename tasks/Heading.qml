import QtQuick
import qs.core
import qs.ui

// The title of a column: a click sorts by it, another turns it around
Item {
    id: root
    property string text
    property string total: ""
    property bool on: false
    property bool up: false
    property bool lead: false
    signal clicked()
    height: 44
    Txt { id: sum; visible: root.total !== ""; anchors.right: parent.right; anchors.rightMargin: 12; y: 4; size: 14; text: root.total; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
    Txt {
        id: words
        x: root.lead ? 12 : parent.width - 12 - width
        y: 24; size: 11
        text: root.text; dim: !root.on && !area.containsMouse
    }
    Chevron {
        visible: root.on
        size: 8; rotation: root.up ? 0 : 180
        x: root.lead ? words.x + words.width + 6 : words.x - 13
        anchors.verticalCenter: words.verticalCenter
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
