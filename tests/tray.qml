import QtQuick
import Qt.labs.platform
// Five tray icons for tests/extras.py
Item {
    Instantiator {
        // More arguments are pictures to show as well
        model: Qt.application.arguments.filter(a => a.endsWith(".png")).concat(["mail-unread", "network-wireless", "bluetooth", "input-keyboard", "drive-harddisk"])
        SystemTrayIcon {
            required property string modelData
            visible: true
            icon.name: modelData.startsWith("/") ? "" : modelData
            icon.source: modelData.startsWith("/") ? "file://" + modelData : ""
            tooltip: modelData
            onActivated: reason => { if (reason === SystemTrayIcon.Trigger) console.log("activated", modelData); }
            menu: Menu { MenuItem { text: "One" } MenuItem { text: "Two" } }
        }
    }
}
