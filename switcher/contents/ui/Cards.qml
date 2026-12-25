import QtQuick
import QtQuick.Effects
import org.kde.kirigami.primitives as K
import org.kde.kwin as KWin

Item {
    id: root
    required property var box
    readonly property int at: box.currentIndex
    readonly property int count: cards.count
    readonly property bool previews: look.style !== "icons"
    readonly property bool named: look.names && previews
    readonly property real gap: 6
    readonly property real pad: 14
    readonly property real inset: 10        // Between the blob and what is on it
    readonly property real head: named ? 34 : 0
    readonly property real foot: look.names && !previews ? 34 : 0
    readonly property real ratio: height > 0 ? Math.max(0.4, Math.min(width / height, 2.4)) : 1.78

    // The largest size at which everything fits
    readonly property var plan: {
        const roomX = width * 0.9 - 2 * pad, roomY = height * 0.86 - 2 * pad - foot;
        let w = look.size, columns = 1, rows = 1, h = 0;
        for (let i = 0; i < 60; i++) {
            columns = Math.max(1, Math.min(count, Math.floor((roomX + gap) / (w + gap))));
            rows = Math.max(1, Math.ceil(count / columns));
            // Fuller rows instead of one window alone in the last
            columns = Math.max(1, Math.ceil(count / rows));
            h = previews ? (w - 2 * inset) / ratio + 2 * inset + head : w;
            if (rows * (h + gap) - gap <= roomY && w <= roomX) break;
            w *= 0.94;
        }
        return { w: Math.floor(w), h: Math.floor(h), columns: columns, rows: rows };
    }
    function spot(i) {
        const row = Math.floor(i / plan.columns), inRow = row === plan.rows - 1 ? count - row * plan.columns : plan.columns;
        return { x: (i - row * plan.columns) * (plan.w + gap) + (plan.columns - inRow) * (plan.w + gap) / 2, y: row * (plan.h + gap) };
    }
    function go(i) { if (count) box.currentIndex = (i % count + count) % count; }

    Look { id: look }

    focus: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left) go(at - 1);
        else if (e.key === Qt.Key_Right) go(at + 1);
        else if (e.key === Qt.Key_Up) { if (at >= plan.columns) go(at - plan.columns); }
        else if (e.key === Qt.Key_Down) { if (at + plan.columns < count) go(at + plan.columns); else if (at < (plan.rows - 1) * plan.columns) go(count - 1); }
        else if (e.key === Qt.Key_Delete && look.close) box.model.close(at);
        else return;
        e.accepted = true;
    }

    Rectangle {
        id: panel
        readonly property Springy pop: Springy { from: 0.9; to: 1; period: 34; damping: Math.max(look.damping, 0.5); enabled: look.animations }
        width: Math.max(root.plan.columns * (root.plan.w + root.gap) - root.gap, root.count ? 0 : 240) + 2 * root.pad
        height: (root.count ? root.plan.rows * (root.plan.h + root.gap) - root.gap : 40) + 2 * root.pad + root.foot
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        scale: pop.value
        opacity: Math.max(0, Math.min((pop.value - 0.9) * 20, 1))
        radius: look.corner ? look.corner + 4 : 0
        color: Qt.alpha(look.panel, look.panelOpacity)
        border.width: look.border
        border.color: look.borderColor

        component Label: Text {
            property real size: 12
            font.family: look.font || Qt.application.font.family
            font.pixelSize: Math.round(size * look.fontScale)
            color: look.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        Label { visible: root.count === 0; anchors.centerIn: parent; text: "No open windows"; color: look.dim; size: 13 }

        // The blob: its leading edge goes first and the other catches up
        Rectangle {
            id: blob
            readonly property var goal: root.spot(Math.max(root.at, 0))
            property bool placed: false
            readonly property Springy l: Springy { damping: look.damping; enabled: look.animations }
            readonly property Springy r: Springy { damping: look.damping; enabled: look.animations }
            readonly property Springy t: Springy { damping: look.damping; enabled: look.animations }
            readonly property Springy b: Springy { damping: look.damping; enabled: look.animations }
            function pair(low, high, from, size) {
                const forth = from > low.to;
                low.period = forth ? look.trail : look.lead;
                high.period = forth ? look.lead : look.trail;
                low.to = from; high.to = from + size;
            }
            function aim() {
                if (!root.count || root.width <= 0) return;
                if (!placed) {      // It starts on the window you are leaving
                    placed = true;
                    const s = root.spot(0);
                    l.to = s.x; r.to = s.x + root.plan.w; t.to = s.y; b.to = s.y + root.plan.h;
                    l.start(l.to); r.start(r.to); t.start(t.to); b.start(b.to);
                }
                pair(l, r, goal.x, root.plan.w);
                pair(t, b, goal.y, root.plan.h);
            }
            // Not callLater, which may come after a quick tap has closed this
            Timer { id: soon; interval: 0; running: true; onTriggered: blob.aim() }
            onGoalChanged: soon.restart()
            visible: root.count > 0 && placed
            x: root.pad + Math.min(l.value, r.value); y: root.pad + Math.min(t.value, b.value)
            width: Math.abs(r.value - l.value); height: Math.abs(b.value - t.value)
            radius: Math.min(look.corner, width / 2, height / 2)
            color: look.blob
        }

        Repeater {
            id: cards
            model: root.box.model
            Item {
                id: card
                required property var model
                required property int index
                readonly property bool now: index === root.at
                readonly property var place: root.spot(index)
                x: root.pad + place.x; y: root.pad + place.y
                width: root.plan.w; height: root.plan.h
                scale: hold.pressed ? 0.96 : 1
                Behavior on scale { enabled: look.animations; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                component AppIcon: K.Icon {
                    source: card.model.icon
                    layer.enabled: look.iconColor < 1
                    layer.effect: MultiEffect { saturation: look.iconColor - 1 }
                }
                Item {
                    id: titleRow
                    visible: root.named
                    x: root.inset + 4; y: 4; height: root.head - 2
                    width: parent.width - 2 * x
                    AppIcon { id: small; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter }
                    Label {
                        x: 26; width: parent.width - x - (cross.visible ? 22 : 0); height: parent.height
                        text: card.model.caption
                        color: card.now ? look.text : look.dim
                    }
                }
                Item {
                    id: frame
                    visible: root.previews
                    x: root.inset; y: root.head + (root.named ? 2 : root.inset)
                    width: parent.width - 2 * x; height: parent.height - y - root.inset
                    // As large as the window's shape allows
                    readonly property real fit: live.implicitWidth > 0 && live.implicitHeight > 0 ? Math.min(width / live.implicitWidth, height / live.implicitHeight, 1) : 0
                    Item {
                        id: picture
                        anchors.centerIn: parent
                        width: Math.round(live.implicitWidth * frame.fit); height: Math.round(live.implicitHeight * frame.fit)
                        visible: frame.fit > 0
                        layer.enabled: true
                        layer.smooth: true
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                        KWin.WindowThumbnail { id: live; anchors.fill: parent; wId: card.model.windowId }
                    }
                    Item {
                        id: shape
                        anchors.fill: picture
                        visible: false
                        layer.enabled: true
                        Rectangle { anchors.fill: parent; radius: Math.min(Math.max(look.corner - root.inset, 0), height / 4) }
                    }
                    AppIcon { visible: !picture.visible; anchors.centerIn: parent; width: Math.min(64, parent.height); height: width }
                    AppIcon { visible: !root.named && picture.visible; width: 32; height: 32; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 26 }
                }
                AppIcon { visible: !root.previews; anchors.centerIn: parent; width: parent.width - 2 * root.inset - 8; height: width }

                MouseArea {
                    id: hold
                    // It may open right under a resting mouse, which should not choose
                    property point first: Qt.point(-1, -1)
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onEntered: first = Qt.point(-1, -1)
                    onPositionChanged: e => {
                        if (first.x < 0) first = Qt.point(e.x, e.y);
                        else if (Math.abs(e.x - first.x) + Math.abs(e.y - first.y) > 3 && !card.now) root.box.currentIndex = card.index;
                    }
                    onClicked: e => { if (e.button === Qt.LeftButton) root.box.model.activate(card.index); else if (look.close) root.box.model.close(card.index); }
                }
                Rectangle {
                    id: cross
                    visible: look.close && card.now && (hold.containsMouse || over.containsMouse) && card.model.closeable
                    x: parent.width - width - 9; y: root.named ? 8 : 6
                    width: 22; height: 22; radius: 11
                    color: over.containsMouse ? look.warn : Qt.lighter(look.blob, 1.4)
                    Repeater { model: [45, -45]; Rectangle { required property int modelData; anchors.centerIn: parent; width: 10; height: 1.6; radius: 1; rotation: modelData; color: over.containsMouse ? "#ffffff" : look.text } }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.box.model.close(card.index) }
                }
            }
        }
        Label {     // One name for all, as icons have no room for theirs
            visible: root.foot > 0 && root.count > 0
            x: root.pad; width: parent.width - 2 * x
            y: parent.height - height - 8; height: root.foot - 4
            horizontalAlignment: Text.AlignHCenter
            size: 13
            text: cards.count, cards.itemAt(root.at)?.model.caption ?? ""
        }
    }
}
