import QtQuick
import Qt.labs.platform
// Five tray icons for tests/extras.py
Item {
    Instantiator {
        model: ["mail-unread", "network-wireless", "bluetooth", "input-keyboard", "drive-harddisk"]
        SystemTrayIcon {
            required property string modelData
            visible: true
            icon.name: modelData
            tooltip: modelData
            onActivated: reason => { if (reason === SystemTrayIcon.Trigger) console.log("activated", modelData); }
            menu: Menu { MenuItem { text: "One" } MenuItem { text: "Two" } }
        }
    }
}
