import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.ui

Sheet {
    id: root
    name: "telemetry"
    readonly property int columns: Config.v.statColumns
    readonly property var cards: Stats.list(Config.v.statCards)
    wide: columns * 222 + 16
    tall: head.height + Math.min(grid.height, 2000) + 32
    component Link: Txt {
        signal clicked()
        dim: !area.containsMouse
        MouseArea { id: area; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: parent.clicked() }
    }
    Item {
        id: head
        x: 18; y: 12
        width: parent.width - 36
        height: 22
        Txt { id: title; text: "telemetry"; size: 13 }
        Link {
            anchors.right: monitor.left; anchors.rightMargin: 16
            text: "bars: " + Config.v.statBars
            onClicked: { const o = ["right", "below", "left", "above", "none"]; Config.set("statBars", o[(o.indexOf(Config.v.statBars) + 1) % o.length]); }
        }
        Link { id: monitor; anchors.right: parent.right; text: "task manager"; onClicked: { Ui.sheet = ""; Actions.run(Config.v.monitorApp); } }
    }
    Flickable {
        x: 8; y: head.y + head.height + 8
        width: parent.width - 16
        height: parent.height - y - 8
        contentHeight: grid.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        GridLayout {
            id: grid
            width: parent.width
            columns: root.columns
            columnSpacing: 8
            rowSpacing: 8
            Repeater {
                model: root.cards
                Rectangle {
                    id: card
                    required property string modelData
                    readonly property bool graphed: Stats.graphs.includes(modelData)
                    readonly property color line: Stats.hot(modelData) ? Config.v.warnColor : Tint.accent
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    implicitHeight: body.height + 24
                    radius: Math.max(Config.v.panelCorner - 8, 4)
                    color: area.containsMouse && graphed ? Qt.lighter(Config.v.cardColor, 1.15) : Config.v.cardColor
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: if (card.graphed) Stats.togglePin(card.modelData) }
                    Column {
                        id: body
                        x: 14; y: 12
                        width: parent.width - 28
                        spacing: 2
                        Item {
                            width: parent.width; height: 20
                            Txt { id: name; text: card.modelData; dim: true; size: 13 }
                            Rectangle { visible: card.graphed && Stats.pinned(card.modelData); anchors.left: name.right; anchors.leftMargin: 8; anchors.verticalCenter: name.verticalCenter; width: 6; height: 6; radius: 3; color: Tint.accent }
                            Txt { anchors.right: parent.right; text: card.graphed ? Stats.value(card.modelData) : ""; size: 14; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
                        }
                        Graph {
                            visible: card.graphed
                            width: parent.width; height: 44
                            values: root.visible ? Stats.history[card.modelData] ?? [] : []
                            highest: card.modelData === "net" ? Math.max(...values, 1) : 100
                            line: card.line
                        }
                        Item { visible: card.graphed; width: 1; height: 4 }
                        Repeater {
                            model: Stats.rows(card.modelData)
                            Item {
                                required property var modelData
                                width: body.width; height: 17
                                Txt { text: parent.modelData[0]; dim: true; width: parent.width - amount.width - 8 }
                                Txt { id: amount; anchors.right: parent.right; text: parent.modelData[1]; font.features: ({ tnum: 1 }) }
                            }
                        }
                    }
                }
            }
        }
    }
}
