pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TM

Singleton {
    readonly property var ids: info.desktopIds
    readonly property int count: info.numberOfDesktops
    readonly property int current: Math.max(ids.indexOf(info.currentDesktop), 0)
    readonly property var currentId: info.currentDesktop
    readonly property var names: info.desktopNames
    function go(index) {
        if (index >= 0 && index < count && index !== current)
            Quickshell.execDetached(["busctl", "--user", "set-property", "org.kde.KWin", "/VirtualDesktopManager",
                "org.kde.KWin.VirtualDesktopManager", "current", "s", String(ids[index])]);
    }
    TM.VirtualDesktopInfo { id: info }
}
