import QtQuick
import qs.core

Row {
    id: root
    property var options: []
    property string value: ""
    signal chosen(string value)
    spacing: 4
    Repeater {
        model: root.options
        Btn { required property string modelData; text: modelData; on: root.value === modelData; onClicked: root.chosen(modelData) }
    }
}
