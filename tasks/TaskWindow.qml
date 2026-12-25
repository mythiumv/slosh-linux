import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

FloatingWindow {
    id: root
    title: "Task manager"
    color: Config.v.panelColor
    onVisibleChanged: if (!visible) Ui.tasks = false
    function look() { return { open: visible }; }
}
