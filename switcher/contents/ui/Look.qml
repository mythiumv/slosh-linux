import QtQuick
import QtCore

// What services/Switcher.qml writes. These are used until it has.
Settings {
    category: "Look"
    location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/slosh/switcher.ini"
    property string style: "previews"
    property int size: 260
    property bool names: true
    property bool close: true
    property bool animations: true
    property real damping: 0.55
    property real lead: 38
    property real trail: 70
    property color panel: "#1b1b1b"
    property real panelOpacity: 1
    property color blob: "#3a3a3a"
    property color text: "#ffffff"
    property color dim: "#9a9a9a"
    property color warn: "#e5484d"
    property int corner: 24
    property int border: 0
    property color borderColor: "#404040"
    property string font: ""
    property real fontScale: 1
    property real iconColor: 1
}
