import QtQuick
import qs.core
import qs.services

// A button with an icon, a name and what it is doing
Rectangle {
    id: root
    property var spec: ({})
    readonly property bool on: spec.on ?? false
    readonly property color ink: on ? (Tint.accent.hslLightness > 0.55 ? "#111111" : "#ffffff") : Config.v.textColor
    radius: Math.min(height / 2, 27)
    color: on ? Tint.accent : area.containsMouse ? Qt.lighter(Config.v.cardColor, 1.3) : Config.v.cardColor
    Behavior on color { enabled: Config.v.animations; ColorAnimation { duration: 140 } }
    scale: press.value
    readonly property Springy press: Springy { to: area.pressed ? 0.95 : 1; enabled: Config.v.animations }
    readonly property bool narrow: width < 110
    Glyph { id: icon; x: root.narrow ? (parent.width - size) / 2 : 16; anchors.verticalCenter: parent.verticalCenter; size: 22; source: root.spec.icon ?? ""; color: root.ink }
    Column {
        visible: !root.narrow
        x: 48; width: parent.width - x - 12
        anchors.verticalCenter: parent.verticalCenter
        Txt { width: parent.width; text: root.spec.name ?? ""; font.weight: Font.DemiBold; color: root.ink }
        Txt { width: parent.width; visible: Config.v.quickNotes && text !== ""; text: root.spec.note ?? ""; size: 11; color: root.on ? Qt.alpha(root.ink, 0.65) : Config.v.dimColor }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => e.button === Qt.RightButton ? root.spec.more() : root.spec.press() }
}
