pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Puts things into the app you were in. Panels close first (Ui.sheet = ""), then call this.
Singleton {
    readonly property bool there: false     // Can press keys in other apps
    property string problem: ""
    // Presses paste in the focused window, for what is on the clipboard already
    function press() {}
    // Pastes this text, then puts back what was on the clipboard before
    function text(words) { Quickshell.clipboardText = words; }
    function act(what, value) {}
}
