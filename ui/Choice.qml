import QtQuick
import qs.core

// Goes on to a second line when there are many
Flow {
    id: root
    property var options: []
    property string value: ""
    signal chosen(string value)
    spacing: 4
    Binding on width { when: root.options.length > 5; value: 340 }
    Repeater {
        model: root.options
        Btn { required property string modelData; text: modelData; on: root.value === modelData; onClicked: root.chosen(modelData) }
    }
}
