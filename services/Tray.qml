pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.core

// Which tray icons sit on the bar and which wait behind the arrow
Singleton {
    id: root
    function names(text) { return text.toLowerCase().split(",").map(s => s.trim()).filter(s => s); }
    function listed(item, list) { return list.some(h => (item.id + " " + item.title).toLowerCase().includes(h)); }
    readonly property var gone: names(Config.v.trayHidden)
    readonly property var kept: names(Config.v.trayKeep)
    readonly property var all: SystemTray.items.values.filter(i => i.status !== Status.Passive && !listed(i, gone))
    readonly property var onBar: Config.v.trayArrow ? all.filter(i => listed(i, kept)) : all
    readonly property var behind: Config.v.trayArrow ? all.filter(i => !listed(i, kept)) : []

    // Ctrl+click moves an icon between the bar and the popup
    function swap(item) {
        const list = Config.v.trayKeep.split(",").map(s => s.trim()).filter(s => s);
        const name = String(item.id || item.title).replace(/,.*/, "").trim();
        if (!name) return;
        Config.set("trayKeep", (listed(item, kept) ? list.filter(s => !listed(item, [s.toLowerCase()])) : list.concat([name])).join(", "));
    }
    // Returns true when the icon wants its menu
    function use(item, gesture) {
        if (gesture === "up" || gesture === "down") item.scroll(gesture === "up" ? 120 : -120, false);
        else if (gesture === "middle") item.secondaryActivate();
        else if (gesture === "left" && !item.onlyMenu) item.activate();
        else return item.hasMenu;
        return false;
    }
}
