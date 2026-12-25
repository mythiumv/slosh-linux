import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

Sheet {
    id: root
    name: "launcher"
    typing: true
    readonly property int columns: Config.v.launcherColumns
    readonly property real cell: 104
    wide: columns * cell + 32
    tall: Config.v.launcherRows * cell + 128
    onOpened: { field.text = ""; grid.currentIndex = 0; grid.positionViewAtBeginning(); field.forceActiveFocus(); }

    readonly property var found: Search.apps(field.text)
    function start(app) {
        if (!app) return;
        Ui.sheet = "";
        Launch.open(app);
    }
    Rectangle {
        id: search
        x: 16; y: 16
        width: parent.width - 32; height: 40; radius: 20
        color: Config.v.cardColor
        Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; source: "search-symbolic"; size: 16 }
        TextInput {
            id: field
            x: 40; width: parent.width - 56
            anchors.verticalCenter: parent.verticalCenter
            color: Config.v.textColor
            selectionColor: Config.v.blobColor
            font.family: Config.v.font || Qt.application.font.family
            font.pixelSize: 14
            clip: true
            onTextChanged: grid.currentIndex = 0
            Keys.onPressed: e => {
                e.accepted = true;
                if (e.key === Qt.Key_Down) grid.moveCurrentIndexDown();
                else if (e.key === Qt.Key_Up) grid.moveCurrentIndexUp();
                else if (e.key === Qt.Key_Tab) grid.moveCurrentIndexRight();
                else if (e.key === Qt.Key_Right && cursorPosition === text.length) grid.moveCurrentIndexRight();
                else if (e.key === Qt.Key_Left && !text) grid.moveCurrentIndexLeft();
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.start(root.found[grid.currentIndex]);
                else e.accepted = false;
            }
            Txt { visible: !parent.text; dim: true; size: 14; text: "Search apps"; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Txt { anchors.centerIn: grid; visible: !root.found.length; dim: true; text: "No app found" }
    GridView {
        id: grid
        x: 16
        anchors.top: search.bottom; anchors.topMargin: 8
        anchors.bottom: power.top; anchors.bottomMargin: 8
        width: root.columns * root.cell
        cellWidth: root.cell; cellHeight: root.cell
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: root.visible ? root.found : [] }
        highlight: Rectangle { radius: Math.max(Config.v.panelCorner - 8, 4); color: Config.v.cardColor }
        highlightMoveDuration: Config.v.animations ? 130 : 0
        delegate: Item {
            id: app
            required property var modelData
            required property int index
            width: root.cell; height: root.cell
            Picture { anchors.horizontalCenter: parent.horizontalCenter; y: 16; size: 44; source: app.modelData.icon || "application-x-executable"; scale: area.pressed ? 0.86 : 1 }
            Txt { x: 6; y: 68; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; text: app.modelData.name; size: 11 }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPositionChanged: grid.currentIndex = app.index
                onClicked: e => {
                    if (e.button === Qt.LeftButton) { root.start(app.modelData); return; }
                    const id = app.modelData.id, pins = Config.v.pinned.split(",").map(s => s.trim()).filter(s => s), on = pins.includes(id);
                    const entry = app.modelData;
                    const list = [{ text: "Open", icon: "arrow-right-symbolic", run: () => Launch.open(entry) },
                        { text: on ? "Unpin" : "Pin to bar", icon: "window-pin-symbolic", run: () => Config.set("pinned", (on ? pins.filter(p => p !== id) : pins.concat([id])).join(",")) }];
                    Ui.menu = list;
                    Ui.trayMenu = null;
                    Ui.sheet = "menu";
                }
            }
        }
    }
    Row {
        id: power
        anchors.right: parent.right; anchors.rightMargin: 16
        anchors.bottom: parent.bottom; anchors.bottomMargin: 12
        spacing: 4
        Repeater {
            // The session dialog asks before it does anything
            model: [["configure-symbolic", "Settings", () => Ui.openSettings()],
                ["system-lock-screen-symbolic", "Lock", () => Quickshell.execDetached(["loginctl", "lock-session"])],
                ["system-suspend-symbolic", "Sleep", () => Quickshell.execDetached(["systemctl", "suspend"])],
                ["system-shutdown-symbolic", "Log out, restart or shut down", () => Quickshell.execDetached(["busctl", "--user", "call", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt", "promptAll"])]]
            Rectangle {
                required property var modelData
                width: 36; height: 36; radius: 18
                color: over.containsMouse ? Config.v.cardColor : "transparent"
                Glyph { anchors.centerIn: parent; source: parent.modelData[0]; size: 18 }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onContainsMouseChanged: hint.text = containsMouse ? parent.modelData[1] : ""; onClicked: { Ui.sheet = ""; parent.modelData[2](); } }
            }
        }
    }
    Txt { id: hint; x: 24; anchors.verticalCenter: power.verticalCenter; dim: true }
}
