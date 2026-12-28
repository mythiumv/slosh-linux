pragma Singleton
import QtQuick
import Quickshell
import "schema.js" as Schema

// What is open, and where on the bar it belongs.
Singleton {
    id: root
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
    // The bar melts into a puddle, changes there, and rises again. 1 is all puddle.
    property real melt: 0
    property var change: null
    function meltInto(what) {
        if (melting.running) return;
        if (!Config.v.animations) { what(); return; }
        change = what;
        melting.start();
    }
    SequentialAnimation {
        id: melting
        NumberAnimation { target: root; property: "melt"; to: 1; duration: 750; easing.type: Easing.InOutCubic }
        PauseAnimation { duration: 200 }
        ScriptAction { script: root.change() }
        PauseAnimation { duration: 650 }
        NumberAnimation { target: root; property: "melt"; to: 0; duration: 900; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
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
