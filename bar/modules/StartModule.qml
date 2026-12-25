import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

Target {
    place: "start"
    tip: "Launcher"
    implicitWidth: Math.max(Config.v.startSize, Config.v.thickness - 2 * Config.v.pillPad)
    implicitHeight: implicitWidth
    readonly property bool plain: Config.v.startPlain && !Config.v.startIcon.includes("/")
    Picture { visible: !parent.plain; anchors.centerIn: parent; source: Config.v.startIcon; size: Config.v.startSize; scale: parent.grow }
    Glyph { visible: parent.plain; anchors.centerIn: parent; source: Config.v.startIcon; size: Config.v.startSize; scale: parent.grow }
}
