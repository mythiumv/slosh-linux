pragma Singleton
import QtQuick
import Quickshell
import "schema.js" as Schema

// What is open, and where on the bar it belongs.
Singleton {
    property string sheet: ""       // "", launcher, telemetry or menu
    property bool settings: false
    property string page: "look"
    property string tab: "sound"    // Of Audio Lab
    property string wanted: ""      // The setting a search led to
    property var screen: null
    property real along: 0          // Middle of the place it opened from
    property bool tasks: false      // The task manager's window
    property var menu: []
    property var trayMenu: null     // A tray icon's menu, shown instead of `menu`
    property var asking: null       // The bar item being clicked right now
    property var from: null         // The one the open sheet belongs to; the blob stays there

    function toggle(name, bar, at) {
        if (sheet === name) { sheet = ""; return; }
        screen = bar ? bar.screen : Quickshell.screens[0];
        along = at ?? 0;
        from = asking;
        sheet = name;
    }
    function openMenu(items, bar, at) {
        menu = items;
        trayMenu = null;
        sheet = "";
        toggle("menu", bar, at);
    }
    // For an icon on a bar, or in the tray popup whose place the blob keeps
    function openTrayMenu(handle, bar, at) {
        const was = from, there = screen;
        trayMenu = handle;
        sheet = "";
        toggle("menu", bar, at);
        if (!bar) { screen = there; from = was; }
    }
    function reopen() { Qt.callLater(() => { settings = false; Qt.callLater(() => settings = true); }); }
    function openSettings(where, key) {
        if (Schema.name(where)) page = where;
        if (key && page === "lab") tab = Schema.tabs.find(t => t[2].includes(Schema.byKey[key]?.group))?.[0] ?? tab;
        wanted = "";
        wanted = key ?? "";
        settings = true;
    }
}
