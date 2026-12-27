import QtQuick
import Quickshell.Widgets
import qs.core
import qs.services
import qs.ui
import "../core/walls.js" as W

// Find wallpapers, and put one on with a click
Column {
    id: root
    width: parent?.width ?? 0
    spacing: 12
    property bool mine: false       // The saved ones instead of a site
    readonly property var show: W.sites[Walls.site].filters
    readonly property var pictures: mine ? Walls.saved.map(p => ({ id: p, name: p.slice(p.lastIndexOf("/") + 1), thumb: Walls.url(p), path: p })) : Walls.found
    readonly property int across: Math.max(2, Math.floor(width / 220))
    Component.onCompleted: { Walls.relist(); if (!Walls.page) Walls.seek(); }
    Flow {
        width: parent.width; spacing: 6
        Repeater { model: Object.keys(W.sites); Btn { required property string modelData; text: modelData === "nasa" ? "NASA" : modelData[0].toUpperCase() + modelData.slice(1); on: !root.mine && Walls.site === modelData; onClicked: { root.mine = false; Walls.site = modelData; } } }
        Btn { text: "Saved  " + Walls.saved.length; icon: "folder-pictures-symbolic"; on: root.mine; onClicked: { root.mine = true; Walls.relist(); } }
    }
    Field { visible: !root.mine; width: parent.width; implicitHeight: 34; hint: W.sites[Walls.site].hint; value: Walls.words; live: true; onEdited: t => Walls.words = t }
    Flow {
        visible: !root.mine && root.show.length > 0
        width: parent.width; spacing: 8
        Repeater {
            model: root.mine ? [] : root.show.filter(f => f !== "color")
            Choice { required property string modelData; rightPadding: 14; options: W.filters[modelData]; value: Walls.filters[modelData]; onChosen: v => Walls.choose(modelData, v) }
        }
    }
    Flow {
        visible: !root.mine && root.show.includes("color")
        width: parent.width; spacing: 6
        Btn { implicitHeight: 24; text: "any color"; on: !Walls.filters.color; onClicked: Walls.choose("color", "") }
        Repeater {
            model: W.colors
            Rectangle {
                id: dot
                required property string modelData
                readonly property bool on: Walls.filters.color === modelData
                width: on ? 40 : 24; height: 24; radius: 12
                color: "#" + modelData
                border.width: on ? 3 : 1; border.color: on ? Config.v.textColor : Qt.alpha(Config.v.textColor, 0.25)
                Behavior on width { enabled: Config.v.animations; SpringAnimation { spring: 5; damping: 0.35 } }
                MouseArea { anchors.fill: parent; onClicked: Walls.choose("color", dot.on ? "" : dot.modelData) }
            }
        }
    }
    Txt { width: parent.width; wrapMode: Text.WordWrap; visible: text !== ""; color: Config.v.warnColor; text: Walls.problem }
    Txt { width: parent.width; wrapMode: Text.WordWrap; visible: text !== ""; dim: true
        text: root.mine ? (root.pictures.length ? "" : "Nothing yet. A wallpaper you click is kept here.") : Walls.found.length ? W.sites[Walls.site].note : Walls.busy ? "Searching…" : Walls.problem ? "" : "Nothing found. Try fewer filters." }
    Grid {
        id: grid
        columns: root.across; spacing: 8
        readonly property real cell: (root.width - spacing * (columns - 1)) / columns
        Repeater {
            model: root.pictures
            ClippingRectangle {
                id: card
                required property var modelData
                readonly property string path: modelData.path ?? Walls.pathOf(modelData)
                readonly property bool on: Walls.current === path
                readonly property bool coming: !root.mine && Walls.getting === modelData.id
                width: grid.cell; height: Math.round(width * 0.62)
                radius: 14
                color: Config.v.cardColor
                scale: area.pressed ? 0.97 : 1
                Behavior on scale { NumberAnimation { duration: 90 } }
                Image {
                    id: picture
                    anchors.fill: parent
                    source: card.modelData.thumb
                    sourceSize.height: 300
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    opacity: status === Image.Ready ? (card.coming ? 0.4 : 1) : 0
                    scale: area.containsMouse ? 1.05 : 1
                    Behavior on opacity { enabled: Config.v.animations; NumberAnimation { duration: 180 } }
                    Behavior on scale { enabled: Config.v.animations; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: card.modelData.path ? Walls.apply(card.path) : Walls.use(card.modelData) }
                Rectangle {
                    visible: words.text !== ""
                    x: 8; y: parent.height - 30; width: Math.min(words.implicitWidth + 18, parent.width - 16); height: 22; radius: 11
                    color: card.on ? Tint.accent : "#cc101010"
                    Txt { id: words; x: 9; width: parent.width - 18; height: parent.height; size: 11; color: card.on && Tint.accent.hslLightness > 0.55 ? "#111111" : "#ffffff"
                        text: card.coming ? "Getting it…" : card.on ? "On your desktop" : area.containsMouse || picture.status === Image.Error ? card.modelData.name : "" }
                }
                Btn { visible: root.mine && !card.on && (area.containsMouse || hover.hovered); anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6; icon: "user-trash-symbolic"; onClicked: Walls.remove(card.path); HoverHandler { id: hover } }
                Rectangle { anchors.fill: parent; radius: card.radius; color: "transparent"; border.width: card.on ? 3 : 0; border.color: Tint.accent }
            }
        }
    }
    Btn { visible: !root.mine && Walls.more && Walls.found.length > 0; anchors.horizontalCenter: parent.horizontalCenter; text: Walls.busy ? "Loading…" : "More"; icon: "go-down-symbolic"; usable: !Walls.busy; onClicked: Walls.next() }
}
