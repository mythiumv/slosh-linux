import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

Grid {
    id: root
    required property var bar
    readonly property bool more: Tray.behind.length > 0
    readonly property bool lively: Config.v.trayViz && Bands.on
    columns: bar.upright ? 1 : Math.max(icons.count + (more ? 1 : 0) + (lively ? 1 : 0), 1)
    spacing: Math.max(Config.v.trayGap - 6, 0)
    Target {        // What is playing
        place: "tray"
        bar: root.bar
        custom: true
        blobbed: root.lively
        tip: "Audio Lab"
        width: root.lively ? spectrum.implicitWidth + 10 : 0
        height: root.lively ? spectrum.implicitHeight + 8 : 0
        onGesture: name => { if (name === "left") Ui.openSettings("lab"); else if (name === "right") Ui.openSettings("system", "trayViz"); }
        Spectrum { id: spectrum; anchors.centerIn: parent; bar: root.bar; wanted: Config.v.trayViz; bars: Config.v.trayVizBars; tall: 18; visible: root.lively; scale: parent.grow }
    }
    Target {
        id: arrow
        place: "tray"
        bar: root.bar
        custom: true
        // Sized rather than hidden: a hidden module would not notice it appearing
        blobbed: root.more
        tip: Ui.sheet === "tray" ? "" : "Hidden icons"
        width: root.more ? Math.max(Config.v.trayArrowSize + 12, 22) : 0
        height: root.more ? Math.max(Config.v.trayArrowSize, Config.v.trayIconSize) + 8 : 0
        onGesture: name => { if (name === "left") Ui.toggle("tray", bar, middle()); else if (name === "right") Ui.openSettings("system"); }
        Chevron {
            visible: root.more
            anchors.centerIn: parent
            size: Config.v.trayArrowSize
            scale: arrow.grow
            // Points where the popup appears, and back once it is open
            rotation: ({ bottom: 0, left: 90, top: 180, right: 270 })[Config.v.edge] + (Ui.sheet === "tray" && Ui.screen === root.bar.screen ? 180 : 0)
            Behavior on rotation { enabled: Config.v.animations; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }
    }
    Repeater {
        id: icons
        model: ScriptModel { values: Tray.onBar }
        Target {
            required property var modelData
            bar: root.bar
            custom: true
            swaps: true
            tip: modelData.tooltipTitle || modelData.title || modelData.id
            width: Config.v.trayIconSize + 6
            height: Config.v.trayIconSize + 8
            onGesture: name => {
                if (name === "ctrl") Tray.swap(modelData);
                else if (Tray.use(modelData, name)) Ui.openTrayMenu(modelData.menu, bar, middle());
            }
            TrayIcon { anchors.centerIn: parent; source: parent.modelData.icon; size: Config.v.trayIconSize; scale: parent.grow }
        }
    }
}
