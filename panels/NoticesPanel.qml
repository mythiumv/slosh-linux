import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui

// Notifications, stacked in a corner next to the bar
PanelWindow {
    id: root
    readonly property bool low: Config.v.edge !== "top"
    readonly property bool leftSide: Config.v.noticeSide === "left"
    readonly property real clear: Config.v.margin + Config.v.thickness + 12
    screen: Quickshell.screens.find(s => Config.v.screens.split(",").map(n => n.trim()).includes(s.name)) ?? Quickshell.screens[0]
    visible: Notices.shown.length > 0
    color: "transparent"
    anchors { bottom: root.low; top: !root.low; right: !root.leftSide; left: root.leftSide }
    margins {
        bottom: Config.v.edge === "bottom" ? root.clear : 12
        top: Config.v.edge === "top" ? root.clear : 12
        right: Config.v.edge === "right" ? root.clear : 12
        left: Config.v.edge === "left" ? root.clear : 12
    }
    implicitWidth: 360
    implicitHeight: Math.min(Math.max(list.height, 1), (screen?.height ?? 1000) - root.clear - 40)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "slosh-notices"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region { item: list }

    Column {
        id: list
        width: parent.width
        anchors.bottom: root.low ? parent.bottom : undefined
        spacing: 8
        Repeater {
            model: ScriptModel { values: root.low ? Notices.shown.slice().reverse() : Notices.shown }
            Rectangle {
                id: card
                required property var modelData
                readonly property bool urgent: modelData?.urgency === NotificationUrgency.Critical
                readonly property var buttons: (modelData?.actions ?? []).filter(a => a.identifier !== "default" && a.text)
                // Icon names can arrive as a picture; treat them as icons again
                readonly property string sent: modelData?.image ?? ""
                readonly property string named: sent.startsWith("image://icon/") ? decodeURIComponent(sent.slice(13)).replace(/\?.*$/, "") : ""
                readonly property string photo: named ? "" : sent
                function plain(t) {     // Some apps send markup without asking
                    return String(t ?? "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]{0,500}>/g, "")
                        .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").slice(0, 1000);
                }
                width: list.width
                height: body.height + 28
                radius: Config.v.panelCorner
                color: Qt.alpha(Config.v.panelColor, Config.v.panelOpacity)
                border.width: urgent ? 1 : Config.v.borderWidth
                border.color: urgent ? Config.v.warnColor : Config.v.borderColor
                scale: pop.value
                opacity: Math.min((pop.value - 0.7) * 5, 1)
                transformOrigin: root.leftSide ? Item.Left : Item.Right
                readonly property Springy pop: Springy { from: Config.v.animations ? 0.7 : 1; to: 1; period: 55; damping: 0.7 }

                Timer {
                    // An app's own time wins, but never too short to read
                    interval: card.modelData?.expireTimeout > 0 ? Math.max(card.modelData.expireTimeout, 2000) : Config.v.noticeTime * 1000
                    running: !area.containsMouse && !card.urgent && card.modelData?.expireTimeout !== 0
                    onTriggered: card.modelData?.expire()
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: e => {
                        const n = card.modelData, open = n.actions.find(a => a.identifier === "default");
                        if (e.button === Qt.LeftButton && open) open.invoke(); else n.dismiss();
                    }
                    Picture {
                        x: 16; y: 14
                        size: 36
                        visible: photo.status !== Image.Ready
                        source: card.named || card.modelData?.appIcon || DesktopEntries.byId(card.modelData?.desktopEntry ?? "")?.icon || "preferences-desktop-notification-bell"
                    }
                    Image {
                        id: photo
                        x: 16; y: 14; width: 36; height: 36
                        source: card.photo
                        sourceSize: Qt.size(96, 96)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    Column {
                        id: body
                        x: 64; y: 14
                        width: parent.width - 80
                        spacing: 3
                        Txt { width: parent.width; text: card.modelData?.appName ?? ""; visible: text !== ""; dim: true; size: 11 }
                        Txt { width: parent.width; text: card.plain(card.modelData?.summary); size: 13; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2 }
                        Txt { width: parent.width; text: card.plain(card.modelData?.body); visible: text !== ""; wrapMode: Text.Wrap; maximumLineCount: area.containsMouse ? 14 : 4 }
                        Flow {
                            width: parent.width
                            visible: card.buttons.length > 0
                            topPadding: 5
                            spacing: 6
                            Repeater {
                                model: card.buttons
                                Btn { required property var modelData; text: modelData.text.slice(0, 40); onClicked: modelData.invoke() }
                            }
                        }
                    }
                }
            }
        }
    }
}
