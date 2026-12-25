import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

import QtQuick.Effects
Grid {
    id: root
    required property var bar
    readonly property bool on: Media.on
    columns: bar.upright ? 1 : 2
    spacing: 4
    visible: on
    verticalItemAlignment: Grid.AlignVCenter
    horizontalItemAlignment: Grid.AlignHCenter
    Target {
        bar: root.bar
        place: "media"
        blobbed: root.on
        tip: root.bar.upright ? Media.title + (Media.artist ? ", " + Media.artist : "") : ""
        readonly property real artSize: Math.min(Config.v.thickness - 12, 48)
        implicitWidth: root.on ? row.width + 12 : 0
        implicitHeight: root.on ? row.height + 4 : 0
        Row {
            id: row
            visible: root.on
            anchors.centerIn: parent
            spacing: 10
            Item {
                visible: Config.v.mediaArt
                width: parent.parent.artSize
                height: width
                scale: parent.parent.grow
                Rectangle { anchors.fill: parent; radius: width / 2; color: Config.v.blobColor }
                Glyph { anchors.centerIn: parent; source: "emblem-music-symbolic"; size: parent.width * 0.5; visible: art.status !== Image.Ready }
                Image {
                    id: art
                    anchors.fill: parent
                    source: Media.art
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(128, 128)
                    visible: false
                }
                Rectangle { id: circle; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                MultiEffect {
                    anchors.fill: parent
                    source: art
                    visible: art.status === Image.Ready
                    maskEnabled: true
                    maskSource: circle
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                    saturation: Config.v.grayscale ? Config.v.iconSaturation - 1 : 0
                    RotationAnimation on rotation {
                        running: Config.v.mediaSpin && Config.v.animations && root.on
                        paused: running && !Media.playing
                        from: 0; to: 360; duration: 9000; loops: Animation.Infinite
                    }
                }
            }
            Column {
                visible: !root.bar.upright
                anchors.verticalCenter: parent.verticalCenter
                width: Config.v.mediaWidth
                spacing: 1
                Txt { width: parent.width; text: Media.title; font.weight: Font.DemiBold }
                Txt { width: parent.width; text: Media.artist; dim: true; size: 11; visible: Config.v.mediaArtist && text !== "" }
                Rectangle {
                    visible: Config.v.mediaProgress && Media.timed
                    width: parent.width; height: 2; radius: 1
                    color: Qt.alpha(Config.v.textColor, 0.25)
                    Rectangle { width: parent.width * Media.progress; height: 2; radius: 1; color: Tint.accent }
                }
            }
        }
    }
    Grid {
        visible: Config.v.mediaButtons && root.on
        columns: root.bar.upright ? 1 : 3
        Repeater {
            model: [["media-skip-backward-symbolic", "previous song"], ["", "play or pause"], ["media-skip-forward-symbolic", "next song"]]
            Target {
                required property var modelData
                bar: root.bar
                custom: true
                blobbed: root.on
                width: 32; height: 32
                onGesture: name => {
                    const p = Media.player;
                    if (name === "up" || name === "down") Audio.step(name === "up" ? 1 : -1);
                    else if (name !== "left" || !p) return;
                    else if (modelData[1] === "next song") { if (p.canGoNext) p.next(); }
                    else if (modelData[1] === "previous song") { if (p.canGoPrevious) p.previous(); }
                    else if (p.canTogglePlaying) p.togglePlaying();
                }
                Glyph {
                    anchors.centerIn: parent
                    size: 16
                    scale: parent.grow
                    source: parent.modelData[0] || (Media.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic")
                }
            }
        }
    }
}
