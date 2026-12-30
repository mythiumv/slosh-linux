import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import org.kde.taskmanager as TM
import org.kde.kirigami.primitives as K
import qs.core
import qs.services
import qs.ui
import "../core/spring.js" as Spring

// Lock, sleep, log out, restart or shut down, over the blurred wallpaper
PanelWindow {
    id: root
    readonly property bool open: Ui.sheet === "power"
    property bool sleeps: true      // What this PC can do, asked once
    property bool firmware: false
    readonly property var rows: [
        { icon: "go-previous-symbolic", name: "Continue", note: "Go back to your desktop" },
        { icon: "system-lock-screen-symbolic", name: "Lock", note: "Keep everything open behind your password", run: ["loginctl", "lock-session"] },
        sleeps && { icon: "system-suspend-symbolic", name: "Sleep", note: "Save power and pick up where you left off", run: ["systemctl", "suspend"] },
        { icon: "system-log-out-symbolic", name: "Log out", note: "Close your apps and go to the login screen", doing: "Logging out", run: leave("logout") },
        { icon: "system-reboot-symbolic", name: "Restart", note: "Close your apps and start the PC again", doing: "Restarting", run: leave("logoutAndReboot", false) },
        firmware && { icon: "configure-symbolic", name: "UEFI firmware settings", note: "Restart into your PC's BIOS", doing: "Restarting into the BIOS", anyway: "Restart anyway", run: leave("logoutAndReboot", true) },
        { icon: "system-shutdown-symbolic", name: "Shut down", note: "Close your apps and turn the PC off", doing: "Shutting down", run: leave("logoutAndShutdown", false) }].filter(r => r)
    // Plasma does it, so apps can still ask about unsaved work. The BIOS wish outlives a
    // logout that was called off, so the others take it back.
    function leave(how, bios) {
        const go = "busctl --user call org.kde.Shutdown /Shutdown org.kde.Shutdown " + how;
        if (bios === undefined || !firmware) return ["sh", "-c", go];
        return ["sh", "-c", "busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager SetRebootToFirmwareSetup b " + bios + (bios ? " && " : "; ") + go];
    }
    Process {
        running: true
        command: ["sh", "-c", "for m in CanSuspend CanRebootToFirmwareSetup; do busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager $m || echo; done"]
        stdout: StdioCollector { onStreamFinished: { const can = text.split("\n").map(l => l.includes("yes")); root.sleeps = can[0]; root.firmware = can[1]; } }
    }
    function look() { return { rows: rows.map(r => r.name), index: index, going: going?.name ?? "", stuck: Notices.stuck !== null, open: apps.count, anyway: anyway, swell: swell.value, moving: moving, paper: [String(paper.source), paper.status === Image.Ready], x: list.x, y: list.y + (heading.height + 34) * list.scale, step: (tall + gap) * list.scale }; }
    readonly property real tall: 74
    readonly property real gap: 10
    readonly property real wide: 470
    readonly property real damping: Math.max(1 - Config.v.bounce / 100, 0.1)
    property int index: 0
    property var going: null
    property bool anyway: true      // Which button Enter presses while apps are still open
    property real shown: 0
    readonly property var t: Spring.make(0)
    readonly property var b: Spring.make(0)
    readonly property var squeeze: Spring.make(0)
    readonly property var grow: [0, 0, 0, 0, 0, 0, 0].map(() => Spring.make(0))
    property bool moving: false
    property var widths: []

    screen: Ui.screen
    visible: open || shown > 0.01
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "slosh-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Behavior on shown { enabled: Config.v.animations; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    onOpenChanged: {
        shown = open ? 1 : 0;
        // Going back while apps are still open calls it off
        if (!open) { sending.stop(); Notices.stuck?.dismiss(); return; }
        going = null; swell.value = 0; index = 0;
        Spring.snap(t, tall / 2); Spring.snap(b, tall / 2);
        rows.forEach((r, i) => { Spring.snap(grow[i], 0); Spring.aim(grow[i], 1, 75, damping + 0.1, 0, i * 38); });
        aim(0); keys.forceActiveFocus();
    }
    function aim(i) {
        const a = i * (tall + gap) + Config.v.blobInset, z = a + tall - 2 * Config.v.blobInset, down = a > t.to;
        Spring.aim(t, a, down ? Config.v.blobTrail : Config.v.blobLead, damping);
        Spring.aim(b, z, down ? Config.v.blobLead : Config.v.blobTrail, damping);
        index = i; moving = true;
    }
    function press(yes) { Spring.aim(squeeze, yes ? Config.v.press : 0, 40, damping); moving = true; }
    function choose() {
        if (going) return;
        const row = rows[index];
        if (row.doing) { going = row; swell.value = 1; sending.sent = false; sending.restart(); return; }
        Ui.sheet = "";
        if (row.run) Quick.run(row.run);
    }
    // Plasma waits 10 seconds for every app to close, then asks in a notification. Shown here instead.
    Connections {
        target: Notices
        function onStuckChanged() {
            if (Notices.stuck) {
                sending.stop();
                if (!root.open) Ui.toggle("power", null, 0);
                if (!root.going) root.going = { doing: "Logging out", anyway: "Log out anyway" };
                swell.value = 1; root.anyway = true; keys.forceActiveFocus();
            } else if (root.open) { sending.sent = true; sending.restart(); }
        }
    }
    function force() { Notices.stuck?.actions[1]?.invoke(); }
    Timer {
        id: sending
        property bool sent: false
        interval: sent ? 12000 : Config.v.animations ? 700 : 50
        // Makes way when nothing came of it, or when Plasma shows the notification itself
        onTriggered: { if (sent) { Ui.sheet = ""; return; } Quick.run(root.going.run); sent = true; restart(); }
    }
    FrameAnimation {
        running: root.moving
        onTriggered: {
            const dt = Config.v.animations ? Math.min(frameTime, 0.05) * Config.v.speed : 60;
            let busy = false;
            for (const s of [root.t, root.b, root.squeeze].concat(root.grow)) busy = Spring.step(s, dt) || busy;
            const full = root.tall - 2 * Config.v.blobInset, high = Math.abs(root.b.x - root.t.x), q = root.squeeze.x;
            const thin = Math.min(Math.max((high - full) * Config.v.blobThin / 100, 0), 40);
            const w = (root.wide - 2 * Config.v.blobInset) * Math.max(root.grow[root.index].x, 0) - thin - 2 * q;
            goo.shapes = root.rows.map((r, i) => { const g = Math.max(root.grow[i].x, 0), w = Math.max(root.wide * g, 0); return Qt.vector4d(20 + w / 2, 20 + i * (root.tall + root.gap) + root.tall / 2, w / 2, root.tall / 2 * Math.min(g * 1.6, 1)); });
            goo.blob = w < 4 ? Qt.vector4d(0, 0, 0, 0) : Qt.vector4d(20 + Config.v.blobInset + thin / 2 + q + w / 2, 20 + (root.t.x + root.b.x) / 2, w / 2, Math.max(high, full * 0.6) / 2 - q);
            root.widths = root.grow.map(g => g.x);
            root.moving = busy;
        }
    }

    LazyLoader { id: tasks; active: Notices.stuck !== null; TM.TasksModel { groupMode: TM.TasksModel.GroupDisabled } }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        opacity: root.shown
        Keys.onPressed: e => {
            const n = root.rows.length;
            if (e.key === Qt.Key_Escape) Ui.sheet = "";
            else if (Notices.stuck) {
                if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Tab, Qt.Key_Backtab].includes(e.key)) root.anyway = !root.anyway;
                else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(e.key) && !e.isAutoRepeat) { if (root.anyway) root.force(); else Ui.sheet = ""; }
            }
            else if (root.going) return;
            else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) root.aim((root.index + 1) % n);
            else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) root.aim((root.index + n - 1) % n);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.choose();
        }
        Rectangle { anchors.fill: parent; color: "#0a0a0a" }
        Image {
            id: paper
            anchors.fill: parent
            source: root.visible ? Tint.wallpaper : ""
            sourceSize.width: 960
            fillMode: Image.PreserveAspectCrop
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: paper
            blurEnabled: true; blur: 1; blurMax: 48
            autoPaddingEnabled: false
            scale: 1.06 - 0.03 * root.shown
        }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.52 }
        MouseArea { anchors.fill: parent; onClicked: if (!root.going) Ui.sheet = "" }

        Item {
            id: list
            x: 96 * scale; y: 84 * scale
            scale: Math.min(1, root.height / (height + 168))
            transformOrigin: Item.TopLeft
            width: root.wide; height: heading.height + 34 + root.rows.length * (root.tall + root.gap)
            Txt { id: heading; x: 6; text: "Choose an option"; size: 38; color: "#ffffff"; font.weight: Font.Light }
            Goo {
                id: goo
                x: -20; y: heading.height + 34 - 20
                width: root.wide + 60; height: root.rows.length * (root.tall + root.gap) + 40
                goo: Math.min(Config.v.goo, root.gap / 1.6)
                corner: Config.v.corner >= 60 ? 999 : Config.v.corner
                sheen: Config.v.sheen
                borderWidth: Config.v.borderWidth
                borderColor: Config.v.borderColor
                pillA: Qt.alpha(Config.v.pillColor, Config.v.pillOpacity)
                pillB: Config.v.pillGradient ? Qt.alpha(Config.v.pillColor2, Config.v.pillOpacity) : pillA
                blobColor: Config.v.blobAccent ? Qt.alpha(Tint.accent, Config.v.blobOpacity) : Qt.alpha(Config.v.blobColor, Config.v.blobOpacity)
            }
            Repeater {
                model: root.rows
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    y: heading.height + 34 + index * (root.tall + root.gap)
                    width: root.wide; height: root.tall
                    opacity: Math.max(0, Math.min(((root.widths[index] ?? 0) - 0.5) * 2, 1))
                    Glyph { x: 26; anchors.verticalCenter: parent.verticalCenter; source: row.modelData.icon; size: 28 }
                    Column {
                        x: 76; anchors.verticalCenter: parent.verticalCenter; spacing: 2; width: parent.width - 100
                        Txt { width: parent.width; text: row.modelData.name; size: 16; font.weight: Font.Medium }
                        Txt { width: parent.width; text: row.modelData.note; size: 12.5; dim: true }
                    }
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -root.gap / 2
                        hoverEnabled: true
                        onPositionChanged: if (!root.going && root.index !== row.index) root.aim(row.index)
                        onPressed: { root.aim(row.index); root.press(true); }
                        onReleased: { root.press(false); if (containsMouse) root.choose(); }
                        onCanceled: root.press(false)
                    }
                }
            }
        }
        // The blob swallows the screen
        Item {
            id: swell
            property real value: 0
            Behavior on value { enabled: root.going !== null && Config.v.animations; NumberAnimation { duration: 620; easing.type: Easing.InOutCubic } }
            anchors.fill: parent
            visible: value > 0
            Rectangle {
                readonly property real k: swell.value
                readonly property real px: list.x + (goo.x + goo.blob.x - goo.blob.z) * list.scale
                readonly property real py: list.y + (goo.y + goo.blob.y - goo.blob.w) * list.scale
                x: px * (1 - k) - 80 * k
                y: py * (1 - k) - 80 * k
                width: goo.blob.z * 2 * list.scale * (1 - k) + (parent.width + 160) * k
                height: goo.blob.w * 2 * list.scale * (1 - k) + (parent.height + 160) * k
                radius: Math.min(height / 2, 37 + 160 * k * (1 - k) * 4)
                color: Qt.tint(Config.v.blobColor, Qt.rgba(0.04, 0.04, 0.04, k))
            }
            Txt { anchors.centerIn: parent; visible: !Notices.stuck; text: root.going?.doing ?? ""; size: 30; color: "#ffffff"; font.weight: Font.Light; opacity: Math.max(0, swell.value * 3 - 2) }
            Column {
                visible: Notices.stuck !== null
                anchors.centerIn: parent
                width: Math.min(560, parent.width - 80)
                spacing: 10
                opacity: Math.max(0, swell.value * 3 - 2)
                Txt { width: parent.width; text: apps.count === 1 ? "1 app is still open" : (apps.count || "Some") + " apps are still open"; size: 30; color: "#ffffff"; font.weight: Font.Light }
                Txt { width: parent.width; text: "To go back and save your work, choose Cancel."; size: 14; color: "#b0b0b0"; wrapMode: Text.WordWrap; bottomPadding: 14 }
                Repeater {
                    id: apps
                    model: tasks.item
                    Row {
                        required property var model
                        required property int index
                        visible: index < 6
                        spacing: 14
                        K.Icon { width: 32; height: 32; source: parent.model.decoration }
                        Txt { width: 500; anchors.verticalCenter: parent.verticalCenter; text: [parent.model.AppName, parent.model.display].filter((t, i, l) => t && l.indexOf(t) === i).join("  ·  "); size: 15; color: "#ffffff" }
                    }
                }
                Row {
                    topPadding: 20
                    spacing: 10
                    Btn { implicitHeight: 38; text: root.going?.anyway ?? (root.going?.name ?? "") + " anyway"; on: root.anyway; onClicked: root.force() }
                    Btn { implicitHeight: 38; text: "Cancel"; on: !root.anyway; onClicked: Ui.sheet = "" }
                }
            }
        }
    }
}
