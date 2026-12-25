import QtQuick
import qs.core
import qs.services

// Text box. `edited` fires on Enter or when it loses focus, not per letter.
Rectangle {
    id: root
    property string value: ""
    property string hint: ""
    property bool live: false
    property alias input: input
    signal edited(string text)
    implicitWidth: 230
    implicitHeight: 30
    radius: 10
    color: Config.v.cardColor
    border.width: input.activeFocus ? 1 : 0
    border.color: Tint.accent
    onValueChanged: if (!input.activeFocus || input.text !== value) { input.text = value; input.cursorPosition = 0; }
    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 12; anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Config.v.textColor
        selectionColor: Tint.accent
        selectedTextColor: Config.v.panelColor
        font.family: Config.v.font || Qt.application.font.family
        font.pixelSize: 12
        selectByMouse: true
        Component.onCompleted: { text = root.value; cursorPosition = 0; }
        onTextEdited: if (root.live) root.edited(text)
        onEditingFinished: if (!root.live && text !== root.value) root.edited(text)
        Txt { visible: !parent.text; dim: true; text: root.hint; anchors.verticalCenter: parent.verticalCenter; width: parent.width }
    }
}
