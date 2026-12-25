import QtQuick
import qs.core
import qs.services
import qs.ui
import "../core/schema.js" as Schema

Column {
    id: root
    width: parent?.width ?? 0
    spacing: 12
    property string place: "start"
    property string open: ""        // Gesture whose list is unfolded
    Flow {
        width: parent.width; spacing: 4
        Repeater {
            model: Schema.modules.filter(m => Schema.actionPlaces[m[0]])
            Btn { required property var modelData; text: modelData[1]; on: root.place === modelData[0]; onClicked: { root.place = modelData[0]; root.open = ""; } }
        }
    }
    Repeater {
        model: Schema.gestures
        Column {
            id: line
            required property var modelData
            readonly property var now: Actions.chosen(root.place, modelData[0])
            width: root.width
            spacing: 6
            Item {
                width: parent.width; height: 32
                Txt { text: line.modelData[1]; size: 13; anchors.verticalCenter: parent.verticalCenter }
                Row {
                    anchors.right: parent.right
                    spacing: 6
                    Field {
                        visible: line.now.do === "command"
                        hint: "Command to run"
                        value: line.now.command ?? ""
                        onEdited: t => Actions.choose(root.place, line.modelData[0], "command", t)
                    }
                    Btn { text: line.now.do; on: root.open === line.modelData[0]; onClicked: root.open = on ? "" : line.modelData[0] }
                }
            }
            Flow {
                visible: root.open === line.modelData[0]
                width: parent.width; spacing: 4
                Repeater {
                    model: Schema.actionNames
                    Btn { required property string modelData; text: modelData; on: line.now.do === modelData
                        onClicked: { Actions.choose(root.place, line.modelData[0], modelData, line.now.command ?? ""); root.open = ""; } }
                }
            }
        }
    }
    Txt { dim: true; size: 11; width: parent.width; wrapMode: Text.WordWrap; text: "App icons and tray icons keep their usual clicks. Commands run in sh as you." }
    Btn { text: "Reset all actions"; onClicked: Config.reset("actions") }
}
