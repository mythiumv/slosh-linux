import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

Target {
    place: "settings"
    tip: "Slosh settings"
    implicitWidth: 28
    implicitHeight: 28
    Glyph { anchors.centerIn: parent; source: "configure-symbolic"; size: Config.v.trayIconSize; scale: parent.grow }
}
