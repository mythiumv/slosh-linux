import QtQuick
import QtQuick.Window
import org.kde.kwin as KWin

// Slosh's Alt+Tab. KWin runs this itself, so it knows the windows, their order
// and when Alt is let go. Slosh writes how it looks to switcher.ini.
KWin.TabBoxSwitcher {
    id: tabBox

    Window {
        id: window
        x: tabBox.screenGeometry.x
        y: tabBox.screenGeometry.y
        width: tabBox.screenGeometry.width
        height: tabBox.screenGeometry.height
        flags: Qt.ToolTip | Qt.BypassWindowManagerHint | Qt.FramelessWindowHint
        color: "transparent"
        visible: tabBox.visible
        onSceneGraphError: () => {}     // Otherwise a graphics reset would end KWin

        // Made anew each time, so it always has the latest look
        Loader {
            anchors.fill: parent
            focus: true
            active: tabBox.visible
            sourceComponent: Cards { box: tabBox }
        }
    }
}
