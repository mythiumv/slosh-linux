import QtQuick
import qs.core
import qs.services
import qs.ui
import "../core/schema.js" as Schema

// One setting, drawn from its entry in the schema
Item {
    id: root
    required property var spec
    readonly property var value: Config.v[spec.key]
    readonly property bool idle: !Schema.works(spec, Config.v)
    opacity: idle ? 0.5 : 1
    width: parent?.width ?? 0
    height: Math.max(words.height, slot.height) + 14
    Column {
        id: words
        anchors.verticalCenter: parent.verticalCenter
        width: root.width - slot.width - back.width - 24
        spacing: 1
        Txt { width: parent.width; text: root.spec.label; size: 13 }
        Txt { width: parent.width; visible: text !== ""; text: root.idle ? root.spec.needs.first : root.spec.key === "superKeys" && Hotkeys.busy.length ? "Used by another app: " + Hotkeys.busy.join(", ") : root.spec.key === "switcher" && Switcher.state === "missing" ? "Not installed. Run install.sh again" : root.spec.key === "vibrance" && Vibrance.why ? "Not available: " + Vibrance.why : root.spec.hint ?? ""; dim: true; size: 11; wrapMode: Text.WordWrap }
    }
    Btn {
        id: back
        anchors.right: slot.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        icon: "edit-undo-symbolic"
        opacity: Config.changed(root.spec.key) ? 0.8 : 0
        visible: opacity > 0
        color: "transparent"
        onClicked: Config.reset(root.spec.key)
    }
    Loader {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: ({ bool: toggle, int: slide, real: slide, color: swatch, choice: choice, font: font })[root.spec.type] ?? field
    }
    Component { id: toggle; Toggle { on: root.value; onToggled: on => Config.set(root.spec.key, on) } }
    Component { id: slide; Slide { step: root.spec.section === "lab" ? Schema.step(root.spec) : 0; width: step ? Math.min(340, Math.max(230, root.width - 230)) : implicitWidth; value: root.value; from: root.spec.min; to: root.spec.max; whole: root.spec.type === "int"; unit: root.spec.unit ?? ""; onMoved: v => Config.set(root.spec.key, v) } }
    Component { id: swatch; Swatch { value: root.value; onPicked: v => Config.set(root.spec.key, v) } }
    Component { id: choice; Choice { options: root.spec.options; value: root.value; onChosen: v => Config.set(root.spec.key, v) } }
    Component { id: field; Field { value: root.value; onEdited: t => Config.set(root.spec.key, t) } }
    Component {
        id: font
        Column {
            spacing: 4
            Field { id: name; value: root.value; hint: "System font"; live: true; onEdited: t => { if (!t || Qt.fontFamilies().includes(t)) Config.set(root.spec.key, t); } }
            Repeater {
                model: name.input.activeFocus && name.input.text ? Qt.fontFamilies().filter(f => f.toLowerCase().includes(name.input.text.toLowerCase()) && f !== root.value).slice(0, 5) : []
                Btn { required property string modelData; width: 230; text: modelData; onClicked: Config.set(root.spec.key, modelData) }
            }
        }
    }
}
