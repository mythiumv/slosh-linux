import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

// The tray icons behind the arrow
Sheet {
    id: root
    name: "tray"
    readonly property real cell: Config.v.trayIconSize + 26
    readonly property int across: Math.min(Math.max(Tray.behind.length, 1), 5)
    wide: across * cell + 20
    tall: grid.height + 20
    Connections {
        target: Tray
        function onBehindChanged() { if (root.open && !Tray.behind.length) Ui.sheet = ""; }
    }
    Grid {
        id: grid
        y: 10
        anchors.horizontalCenter: parent.horizontalCenter
        columns: root.across
        Repeater {
            model: ScriptModel { values: Tray.behind }
            Rectangle {
                id: spot
                required property var modelData
                width: root.cell; height: root.cell
                radius: width / 2
                color: area.containsMouse ? Config.v.cardColor : "transparent"
                TrayIcon {
                    anchors.centerIn: parent
                    source: spot.modelData.icon
                    size: Config.v.trayIconSize + 2
                    scale: press.value
                }
                // Its name, just outside the popup
                Rectangle {
                    readonly property string name: spot.modelData.tooltipTitle || spot.modelData.title || spot.modelData.id
                    visible: area.containsMouse && Config.v.tooltips && root.open
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.edge === "top" ? grid.height - spot.y + 18 : -spot.y - height - 18
                    width: label.width + 24; height: label.height + 12
                    radius: Math.min(height / 2, 14)
                    color: Config.v.panelColor
                    border.color: Config.v.cardColor
                    Txt { id: label; anchors.centerIn: parent; text: parent.name; width: Math.min(implicitWidth, 360) }
                }
                readonly property Springy press: Springy { to: area.pressed ? 0.86 : 1; enabled: Config.v.animations }
                QsMenuAnchor {
                    id: menu
                    menu: spot.modelData.menu
                    anchor.item: spot
                    anchor.edges: Edges.Top
                    anchor.gravity: Edges.Top
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onWheel: e => Tray.use(spot.modelData, (e.angleDelta.y || e.angleDelta.x) > 0 ? "up" : "down")
                    onClicked: e => {
                        const item = spot.modelData;
                        if (e.button === Qt.LeftButton && e.modifiers & Qt.ControlModifier) { Tray.swap(item); return; }
                        const name = e.button === Qt.LeftButton ? "left" : e.button === Qt.MiddleButton ? "middle" : "right";
                        if (Tray.use(item, name)) menu.open();
                        else if (name === "left") Ui.sheet = "";
                    }
                }
            }
        }
    }
}
