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
    Column {
        id: col
        anchors.centerIn: parent
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, Config.v.clockFormat); size: Config.v.clockSize; font.bold: Config.v.clockBold; font.features: ({ tnum: 1 }) }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, Config.v.dateFormat); visible: text !== "" && !bar.upright; size: Config.v.dateSize }
    }
}
