import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

Target {
    place: "clock"
    tip: Qt.formatDate(clock.date, "dddd, d MMMM yyyy")
    implicitWidth: col.width + 12
    implicitHeight: col.height + 4
    SystemClock { id: clock; precision: Config.v.clockFormat.includes("s") ? SystemClock.Seconds : SystemClock.Minutes }
    // Something came in since you last looked
    Rectangle {
        anchors { left: col.right; leftMargin: -1; top: col.top; topMargin: 1 }
        width: 6; height: 6; radius: 3
        color: Tint.accent
        visible: dot.value > 0.05
        scale: dot.value
        readonly property Springy dot: Springy { id: dot; from: 0; to: Notices.unread && Config.v.notices ? 1 : 0; enabled: Config.v.animations }
    }
    Column {
        id: col
        anchors.centerIn: parent
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, Config.v.clockFormat); size: Config.v.clockSize; font.bold: Config.v.clockBold; font.features: ({ tnum: 1 }) }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Countdown.on ? Countdown.text : Qt.formatDateTime(clock.date, Config.v.dateFormat); visible: text !== "" && (!bar.upright || Countdown.on); opacity: Countdown.resting ? 0.5 : 1; font.features: ({ tnum: 1 }); color: Countdown.on ? Tint.accent : Config.v.textColor; size: Config.v.dateSize }
    }
}
