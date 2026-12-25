pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Alt+Tab. KWin shows it (see switcher/); this tells it how to look.
Singleton {
    id: root
    property string state: ""
    property string mode: "check"
    readonly property bool on: Config.v.switcher
    readonly property string look: {
        const v = Config.v, o = {
            style: v.switcherStyle, size: v.switcherStyle === "icons" ? v.switcherIcon : v.switcherSize, names: v.switcherNames, close: v.switcherClose,
            animations: v.animations, damping: 1 - v.bounce / 100, lead: v.blobLead / v.speed, trail: v.blobTrail / v.speed,
            panel: v.panelColor, panelOpacity: v.panelOpacity, blob: v.blobColor, text: v.textColor, dim: v.dimColor, warn: v.warnColor,
            corner: v.panelCorner, border: v.borderWidth, borderColor: v.borderColor, font: v.font, fontScale: v.fontScale,
            peek: v.switcherPeek, iconColor: v.grayscale ? v.iconSaturation : 1
        };
        return "[Look]\n" + Object.keys(o).map(k => k + "=\"" + String(o[k]).replace(/[\\"\n]/g, "") + "\"\n").join("");
    }
    onLookChanged: wait.restart()
    onOnChanged: { mode = on ? "on" : "off"; wait.restart(); }
    Component.onCompleted: wait.restart()
    Timer {
        id: wait
        interval: 250
        onTriggered: {
            if (helper.running) { restart(); return; }
            helper.command = ["python3", "-I", Quickshell.shellPath("scripts/switcher.py"), root.on ? root.mode : "off", root.look];
            root.mode = "check";
            helper.running = true;
        }
    }
    Process {
        id: helper
        stdout: StdioCollector {
            onStreamFinished: {
                root.state = text.trim();
                // Another one was picked in System Settings, which counts
                if (root.state === "other" && root.on && root.mode === "check") Config.set("switcher", false);
            }
        }
    }
}
