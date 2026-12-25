pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TM
import qs.core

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
    // As many as the settings ask for. 0 leaves them as they are in Plasma.
    readonly property int wanted: Config.v.desktopCount
    onWantedChanged: matching.restart()
    Component.onCompleted: matching.restart()
    function kwin(args) { Quickshell.execDetached(["busctl", "--user", "call", "org.kde.KWin", "/VirtualDesktopManager", "org.kde.KWin.VirtualDesktopManager"].concat(args)); }
    Timer {
        id: matching
        property int tries: 0
        interval: 500
        onTriggered: {
            if (wanted < 1 || count === wanted || !ids.length) { tries = 0; return; }
            if (count < wanted) kwin(["createDesktop", "us", String(count), "Desktop " + (count + 1)]);
            else kwin(["removeDesktop", "s", String(ids[count - 1])]);
            if (++tries < 40) restart();       // One at a time, seeing each arrive
            else tries = 0;
        }
    }
    TM.VirtualDesktopInfo { id: info }
}
