import QtQuick
import qs.core
import qs.services

Rectangle {
    id: root
    property string text: ""
    property string icon: ""
    property bool on: false
    property bool usable: true
    signal clicked()
    implicitWidth: row.width + (text ? 26 : 16)
    implicitHeight: 30
    radius: height / 2
    opacity: usable ? 1 : 0.4
    color: on ? Tint.accent : area.containsMouse && usable ? Qt.lighter(Config.v.cardColor, 1.35) : Config.v.cardColor
    readonly property color ink: on ? (Tint.accent.hslLightness > 0.55 ? "#111111" : "#ffffff") : Config.v.textColor
    scale: area.pressed && usable ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Glyph { visible: root.icon !== ""; source: root.icon; size: 16; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: root.text !== ""; text: root.text; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: if (root.usable) root.clicked() }
}
