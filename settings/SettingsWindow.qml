import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import "../core/schema.js" as Schema

FloatingWindow {
    id: root
    title: "Slosh settings"
    implicitWidth: 980
    implicitHeight: 700
    minimumSize: Qt.size(760, 460)
    color: Config.v.panelColor
    onVisibleChanged: if (!visible) Ui.settings = false
    readonly property string query: find.input.text.trim().toLowerCase()
    readonly property var special: ({ layout: "LayoutPage", actions: "ActionsPage", custom: "CustomPage", profiles: "ProfilesPage" })
    readonly property var rows: query
        ? Schema.S.filter(s => [s.label, s.hint, s.group, s.key].join(" ").toLowerCase().includes(query))
        : Schema.S.filter(s => s.section === Ui.page)

    Item {
        id: side
        width: 200; height: parent.height
        Txt { x: 24; y: 20; text: "Slosh"; size: 22; font.weight: Font.Bold }
        Field { id: find; x: 14; y: 60; width: 172; hint: "Search settings"; live: true }
        // The blob, resting on the open page
        Rectangle {
            property real upper: 104 + Math.max(Schema.sections.findIndex(s => s[0] === Ui.page), 0) * 36
            property real lower: upper + 34
            Behavior on upper { SpringAnimation { spring: 6; damping: 0.36 } }
            Behavior on lower { SpringAnimation { spring: 3.4; damping: 0.32 } }
            visible: !root.query
            x: 14; width: 172; radius: 17
            y: Math.min(upper, lower - 20)
            height: Math.max(lower - upper, 20)
            color: Config.v.cardColor
        }
        Repeater {
            model: Schema.sections
            Item {
                required property var modelData
                required property int index
                x: 14; y: 104 + index * 36; width: 172; height: 34
                Txt { x: 14; anchors.verticalCenter: parent.verticalCenter; size: 13; text: parent.modelData[1]; dim: Ui.page !== parent.modelData[0] && !area.containsMouse }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { find.input.text = ""; Ui.page = parent.modelData[0]; } }
            }
        }
        Btn { x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; text: "Undo"; icon: "edit-undo-symbolic"; usable: Config.canUndo; onClicked: Config.undo() }
    }
    Flickable {
        id: scroll
        x: 216; y: 0
        width: parent.width - 232; height: parent.height
        contentHeight: page.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Connections { target: Ui; function onPageChanged() { scroll.contentY = 0; } }
        Column {
            id: page
            y: 22
            width: parent.width - 12
            spacing: 4
            Txt { visible: Config.problem !== ""; width: parent.width; wrapMode: Text.WordWrap; color: Config.v.warnColor; text: Config.problem }
            Txt { size: 18; font.weight: Font.DemiBold; bottomPadding: 8; text: root.query ? root.rows.length + " found" : Schema.sections.find(s => s[0] === Ui.page)?.[1] ?? "" }
            Presets { visible: !root.query && Ui.page === "look"; all: Schema.themes }
            Presets { visible: !root.query && Ui.page === "motion"; all: Schema.motionPresets }
            Loader {
                width: parent.width
                active: !root.query && Ui.page in root.special
                visible: active
                source: active ? root.special[Ui.page] + ".qml" : ""
            }
            Repeater {
                model: root.rows
                Column {
                    required property var modelData
                    required property int index
                    readonly property bool first: index === 0 || root.rows[index - 1]?.group !== modelData.group
                    width: page.width
                    Txt { visible: parent.first; topPadding: 16; bottomPadding: 2; dim: true; font.weight: Font.DemiBold; text: parent.modelData.group }
                    SettingRow { spec: parent.modelData }
                }
            }
        }
    }
    component Presets: Flow {
        id: presets
        property var all: ({})
        width: page.width
        spacing: 6
        Repeater { model: Object.keys(presets.all); Btn { required property string modelData; text: modelData; onClicked: Config.preset(presets.all, modelData) } }
    }
}
