import QtQuick
import qs.core
import qs.services
import qs.ui
import "../core/lab.js" as L
import "../core/schema.js" as Schema

// An Audio Lab slider by its setting: a way back, and Boost for more than the usual range
Item {
    id: root
    required property string key
    property var sound: Lab.general      // Whose slider it is
    readonly property var spec: Schema.byKey[key]
    readonly property var limits: L.limits(spec, root.sound.v)
    readonly property bool narrow: width < 600
    readonly property bool boost: spec.key + "Limit" in Schema.byKey
    width: parent?.width ?? 0
    height: narrow ? words.height + 40 : Math.max(words.height, 30) + 8
    Column {
        id: words
        y: root.narrow ? 0 : (parent.height - height) / 2
        width: root.narrow ? parent.width : row.x - 8
        spacing: 1
        Txt { width: parent.width; text: root.spec.label; size: 13 }
        Txt { width: parent.width; visible: text !== ""; text: root.spec.hint; dim: true; size: 11; wrapMode: Text.WordWrap }
    }
    Row {
        id: row
        anchors.right: parent.right
        y: root.narrow ? parent.height - 34 : (parent.height - 30) / 2
        spacing: 6
        Btn { icon: "edit-undo-symbolic"; color: "transparent"; opacity: root.sound.changed(root.key) ? 0.8 : 0; usable: opacity > 0; onClicked: root.sound.reset(root.key) }
        Slide {
            width: Math.min(340, root.width - 110)
            from: root.limits.low; to: root.limits.high; neutral: root.spec.low < 0 ? 0 : from
            step: root.spec.step; unit: root.spec.unit
            value: L.held(root.spec, root.sound.v)
            onMoved: v => root.sound.set(root.key, v)
        }
        Item { width: 62; height: 30; Btn { visible: root.boost; anchors.fill: parent; text: "Boost"; on: L.boosted(root.sound.v, root.key); onClicked: root.sound.toggleBoost(root.key) } }
    }
}
