import QtQuick
import Quickshell
import qs.core
import qs.ui

// One group of settings, with the less common ones behind More
Rectangle {
    id: root
    property string title
    property var rows: []
    property int hidden: 0          // How many More would bring
    property bool open: false
    property bool link: false       // The title leads to its page
    signal turn()
    signal follow()
    function row(key) { for (let i = 0; i < list.count; i++) if (list.itemAt(i)?.modelData.key === key) return list.itemAt(i); return null; }
    width: parent?.width ?? 0
    height: 40 + column.height + (rows.length ? 10 : 4)
    radius: 20
    color: Qt.alpha(Config.v.cardColor, 0.5)
    clip: turning
    // Only More moves it, not the first layout or a longer hint
    property bool turning: false
    Behavior on height {
        enabled: root.turning && Config.v.animations
        SpringAnimation { spring: 6; damping: 0.45; epsilon: 0.5; onRunningChanged: if (!running) root.turning = false }
    }
    Txt {
        id: head
        x: 18; y: 12
        width: Math.min(implicitWidth, parent.width - 130)
        size: 13; font.weight: Font.DemiBold
        text: root.title
        font.underline: over.containsMouse
        MouseArea { id: over; anchors.fill: parent; enabled: root.link; hoverEnabled: root.link; cursorShape: root.link ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: root.follow() }
    }
    Btn {
        id: more
        visible: root.hidden > 0 || root.open
        anchors.right: parent.right; anchors.rightMargin: 12; y: 7
        implicitHeight: 26
        text: root.open ? "Less" : root.hidden + " more"
        icon: root.open ? "go-up-symbolic" : "go-down-symbolic"
        onClicked: { root.turning = Config.v.animations; root.turn(); }
    }
    Column {
        id: column
        x: 18; y: 40; width: root.width - 36
        Repeater {
            id: list
            // Keeps the rows that stay, so one being dragged is never made anew
            model: ScriptModel { objectProp: "key"; values: root.rows }
            SettingRow { required property var modelData; spec: modelData }
        }
    }
}
