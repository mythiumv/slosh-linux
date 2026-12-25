import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

import Quickshell.Services.UPower
Target {
    readonly property var battery: UPower.displayDevice
    readonly property bool there: battery?.ready && battery.isLaptopBattery ? true : false
    place: "battery"
    blobbed: there
    tip: there ? Math.round(battery.percentage * 100) + "%" + (UPower.onBattery ? "" : ", plugged in") : ""
    implicitWidth: there ? row.width + 12 : 0
    implicitHeight: there ? row.height + 8 : 0
    Row {
        id: row
        visible: parent.there
        anchors.centerIn: parent
        spacing: 6
        Glyph { source: parent.parent.battery?.iconName ?? ""; size: Config.v.trayIconSize }
        Txt { text: Math.round((parent.parent.battery?.percentage ?? 0) * 100) + "%"; visible: !bar.upright; anchors.verticalCenter: parent.verticalCenter }
    }
}
