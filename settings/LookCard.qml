import QtQuick
import qs.core
import qs.ui
import "../core/schema.js" as Schema

// What a look will be like, drawn small in its own colors
Rectangle {
    id: root
    property var look: ({})
    readonly property var v: Object.assign(Schema.defaults(), look)
    readonly property bool upright: v.edge === "left" || v.edge === "right"
    readonly property real tall: Math.min(v.thickness, 60) * 0.7
    // The pills' places, with every module as wide as the next
    readonly property var pills: {
        const long = p => 14 + p.reduce((n, m) => n + ({ search: 56, tasks: 60, media: 76, stats: 90, title: 60, clock: 44 }[m] ?? 22), 0), gap = Math.max(v.pillGap * 0.7, 3), sum = l => l.reduce((n, p) => n + long(p) + gap, -gap);
        const out = [], lay = (list, at) => { for (const p of list) { out.push({ x: at, w: long(p), name: p[0] }); at += long(p) + gap; } };
        lay(v.layout.start, 14); lay(v.layout.end, width - 14 - sum(v.layout.end)); lay(v.layout.center, (width - sum(v.layout.center)) / 2);
        return out.filter(p => p.x >= 0 && p.x + p.w <= width).slice(0, 12);
    }
    height: 112
    radius: 16
    gradient: Gradient { GradientStop { position: 0; color: "#3a4250" } GradientStop { position: 1; color: "#8b93a0" } }
    Row {
        x: 16; y: 14; spacing: 8
        Repeater {
            model: ["accent", "blobColor", "pillColor", "panelColor", "cardColor", "textColor"]
            Rectangle { required property string modelData; width: 22; height: 22; radius: 11; color: root.v[modelData]; border.width: 1; border.color: "#40ffffff" }
        }
        Text { anchors.verticalCenter: parent.verticalCenter; color: "#ffffff"; font.family: root.v.font || Qt.application.font.family; font.pixelSize: 12; text: root.upright ? "  Bar on the " + root.v.edge : root.v.edge === "top" ? "  Bar at the top" : "" }
    }
    Goo {
        readonly property real line: height - 12 - root.tall / 2
        readonly property var home: root.pills[0]
        width: parent.width; height: 74; y: parent.height - height
        shapes: root.pills.map(p => Qt.vector4d(p.x + p.w / 2, line, p.w / 2, root.tall / 2))
        blob: root.v.blob && home ? Qt.vector4d(home.x + root.tall / 2 + 2, line, root.tall / 2 - 3, root.tall / 2 - 3) : Qt.vector4d(0, 0, 0, 0)
        goo: Math.min(root.v.goo, 3)
        corner: root.v.corner >= 60 ? 999 : root.v.corner * 0.7
        sheen: root.v.sheen; borderWidth: root.v.borderWidth; borderColor: root.v.borderColor
        glow: root.v.glow * 0.7; glowColor: Qt.alpha(root.v.glowColor, root.v.glowOpacity)
        pillA: Qt.alpha(root.v.pillColor, root.v.pillOpacity)
        pillB: root.v.pillGradient ? Qt.alpha(root.v.pillColor2, root.v.pillOpacity) : pillA
        blobColor: Qt.alpha(root.v.blobAccent ? root.v.accent : root.v.blobColor, root.v.blobOpacity)
        Repeater {      // Stand-ins for the words on it
            model: root.pills
            Rectangle { required property var modelData; visible: modelData.w > 44; x: modelData.x + modelData.w * 0.4; y: parent.line - 2; width: modelData.w * 0.4; height: 4; radius: 2; color: root.v.textColor; opacity: 0.8 }
        }
    }
}
