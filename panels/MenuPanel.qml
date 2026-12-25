import QtQuick
import qs.core
import qs.ui

Sheet {
    id: root
    name: "menu"
    wide: 250
    tall: list.height + 16
    Column {
        id: list
        x: 8; y: 8
        width: parent.width - 16
        Repeater {
            model: Ui.menu
            Rectangle {
                required property var modelData
                readonly property bool line: !modelData.text
                width: list.width
                height: line ? 9 : 32
                radius: Math.max(Config.v.panelCorner - 8, 4)
                color: !line && area.containsMouse ? Config.v.cardColor : "transparent"
                Rectangle { visible: parent.line; anchors.centerIn: parent; width: parent.width - 20; height: 1; color: Config.v.cardColor }
                Glyph { visible: !parent.line; x: 10; anchors.verticalCenter: parent.verticalCenter; source: parent.modelData.icon ?? ""; size: 16 }
                Txt { visible: !parent.line; x: 36; width: parent.width - 46; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.text ?? "" }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    enabled: !parent.line
                    hoverEnabled: true
                    onClicked: { const run = parent.modelData.run; Ui.sheet = ""; run(); }
                }
            }
        }
    }
}
