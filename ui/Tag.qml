import QtQuick
import qs.core

// Words on a slider that read the same whatever its fill covers: on a pill of their own, or
// without one in two colors, cut where the fill ends
Item {
    id: root
    property string text
    property real size: 12
    property bool pill: true
    property real most: Infinity        // Longer ones end in dots
    property real edge: 0               // Where the fill ends, in the slider
    property color ink                  // For words on the fill
    readonly property real cut: pill ? 0 : Math.max(0, Math.min(edge - x, width))
    implicitWidth: words.width + 18
    implicitHeight: words.implicitHeight + 8
    visible: text !== ""
    component Words: Txt { text: root.text; size: root.size; width: Math.min(Math.ceil(implicitWidth), root.most - 18); font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
    Rectangle { anchors.fill: parent; visible: root.pill; radius: height / 2; color: Qt.alpha(Config.v.pillColor, 1) }
    Item { x: root.cut; width: root.width - x; height: root.height; clip: !root.pill; Words { id: words; x: 9 - parent.x; anchors.verticalCenter: parent.verticalCenter } }
    Item { width: root.cut; height: root.height; clip: true; visible: width > 0; Words { x: 9; anchors.verticalCenter: parent.verticalCenter; color: root.ink } }
}
