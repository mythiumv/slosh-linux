import QtQuick
import qs.core

// Apps send all kinds of pictures. This measures each one, so they come out
// equally big, sharp and, if wanted, in one color.
Item {
    id: root
    property string source
    property real size: 18
    readonly property bool single: Config.v.trayStyle === "one color"
    readonly property bool named: source.startsWith("image://icon/")     // From the icon theme, sharp at any size
    property int asked: 0           // Size to ask the theme for, once its padding is known
    property var measured: null     // { x, y, w, h, low, high }, 0 to 1
    implicitWidth: size
    implicitHeight: size
    opacity: Config.v.iconOpacity
    onSourceChanged: { asked = 0; paper.pending = true; }
    onSizeChanged: { asked = 0; paper.pending = true; }

    Image {
        id: picture
        source: root.source
        visible: false
        readonly property int wish: root.named ? root.asked || root.size : 96
        sourceSize: Qt.size(wish, wish)
        onStatusChanged: if (status === Image.Ready) paper.requestPaint()
        onSourceChanged: if (status === Image.Ready) paper.requestPaint()
        onSourceSizeChanged: if (status === Image.Ready) paper.requestPaint()
    }
    Canvas {
        id: paper
        width: 48; height: 48
        opacity: 0
        // A window that was never open has nothing to paint with yet
        property bool pending: true
        onAvailableChanged: requestPaint()
        Timer { interval: 30; repeat: true; running: paper.pending && picture.status === Image.Ready && !!root.Window.window?.visible; onTriggered: paper.requestPaint() }
        onPaint: {
            if (picture.status !== Image.Ready) return;
            pending = false;
            const c = getContext("2d");
            c.clearRect(0, 0, width, height);
            c.drawImage(picture, 0, 0, width, height);
            const d = c.getImageData(0, 0, width, height).data, tones = [];
            let x0 = width, y0 = height, x1 = -1, y1 = -1;
            for (let y = 0, i = 0; y < height; y++) for (let x = 0; x < width; x++, i += 4) {
                if (d[i + 3] < 40) continue;
                x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
                if (d[i + 3] > 220) tones.push((0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]) / 255);
            }
            if (x1 < 0) { root.measured = null; return; }
            tones.sort((a, b) => a - b);
            const at = p => tones.length ? tones[Math.floor((tones.length - 1) * p)] : 0;
            const m = { x: x0 / width, y: y0 / height, w: (x1 + 1 - x0) / width, h: (y1 + 1 - y0) / height, low: at(0.04), high: at(0.96) };
            root.measured = m;
            // Very thin icons, such as a line, keep some of their padding
            if (root.named && !root.asked) root.asked = Math.round(root.size / Math.max(m.w, m.h, 0.6));
        }
    }
    ShaderEffect {
        anchors.fill: parent
        visible: picture.status === Image.Ready
        readonly property var m: root.measured ?? { x: 0, y: 0, w: 1, h: 1, low: 0, high: 1 }
        // How big the whole picture is drawn, so that what is in it fills the icon
        readonly property real whole: root.named ? picture.wish : root.size / Math.max(m.w, m.h, 0.6)
        function start(at, length) { const s = root.size / 2 - (at + length / 2) * whole; return root.named ? Math.round(s) : s; }
        property var source: picture
        property real low: m.low
        property real high: m.high
        property real single: root.single ? 1 : 0
        property real saturation: Config.v.grayscale ? Config.v.iconSaturation : 1
        property real taps: picture.implicitWidth > whole * 1.2 ? 1 : 0
        property point shift: Qt.point(-start(m.x, m.w) / whole, -start(m.y, m.h) / whole)
        property point part: Qt.point(root.size / whole, root.size / whole)
        property size size: Qt.size(width, height)
        property color ink: Config.v.textColor
        fragmentShader: Qt.resolvedUrl("../shaders/tray.frag.qsb")
    }
}
