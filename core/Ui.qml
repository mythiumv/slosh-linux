pragma Singleton
import QtQuick
import Quickshell

// What is open, and where on the bar it belongs.
Singleton {
    property string sheet: ""       // "", launcher, telemetry or menu
    property bool settings: false
    property string page: "look"
    property var screen: null
    property real along: 0          // Middle of the place it opened from
    property var menu: []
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
        sheet = "";
        toggle("menu", bar, at);
    }
    function reopen() { Qt.callLater(() => { settings = false; Qt.callLater(() => settings = true); }); }
    function openSettings(where) {
        if (where) page = where;
        settings = true;
    }
}
