import QtQuick
import qs.core
import qs.services
import qs.panels
import qs.ui

// One part of the PC: what it is, how busy it has been, and its details
Flickable {
    id: root
    property string part: "cpu"
    readonly property string kind: part.split(":")[0]
    readonly property string device: part.slice(kind.length + 1)
    readonly property var now: Procs.now
    readonly property var disk: now?.disks.find(d => d.name === device) ?? null
    readonly property var net: now?.nets.find(n => n.name === device) ?? null
    contentHeight: body.height
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    onPartChanged: contentY = 0

    function size(b) { return b === null || b === undefined ? "-" : b >= 1e12 ? (b / 1e12).toFixed(1) + " TB" : b >= 1073741824 ? (b / 1073741824).toFixed(1) + " GB" : b >= 1048576 ? (b / 1048576).toFixed(b < 10485760 ? 1 : 0) + " MB" : Math.round(b / 1024) + " KB"; }
    function rate(b) { return b >= 1e6 ? (b / 1e6).toFixed(1) + " MB/s" : Math.round((b ?? 0) / 1e3) + " KB/s"; }
    function num(v, digits, unit) { return v === null || v === undefined ? "-" : v.toFixed(digits) + unit; }
    function span(s) { const p = n => String(n).padStart(2, "0"); return Math.floor(s / 86400) + ":" + p(Math.floor(s / 3600) % 24) + ":" + p(Math.floor(s / 60) % 60) + ":" + p(Math.floor(s % 60)); }

    readonly property var words: {
        const n = now;
        if (!n) return ["", ""];
        switch (kind) {
        case "cpu": return ["CPU", n.pc.model];
        case "memory": return ["Memory", size(n.mem.total)];
        case "disk": return ["Disk", disk ? (disk.model || disk.name) : device];
        case "net": return [net?.wifi ? "Wi-Fi" : "Network", device];
        case "gpu": return ["GPU", n.gpu?.name ?? ""];
        }
        return ["", ""];
    }
    // { title, key(s) in the history, highest or 0 for as high as it gets }
    readonly property var graphs: kind === "cpu" ? [{ title: "Utilization", key: "cpu", top: 100 }]
        : kind === "memory" ? [{ title: "Memory in use", key: "memory", top: 100 }]
        : kind === "disk" ? [{ title: "Active time", key: "disk:" + device, top: 100 }, { title: "Transfer rate", key: "diskread:" + device, second: "diskwrite:" + device, legend: "read bright, write gray", top: 0 }]
        : kind === "net" ? [{ title: "Throughput", key: "net:" + device, second: "netup:" + device, legend: "receive bright, send gray", top: 0 }]
        : [{ title: "Utilization", key: "gpu", top: 100 }, { title: "Memory in use", key: "vram", top: 100 }]
    readonly property var big: {
        const n = now;
        if (!n) return [];
        switch (kind) {
        case "cpu": return [["Utilization", num(n.cpu.load, 0, "%")], ["Speed", num(n.cpu.clock, 2, " GHz")], ["Processes", String(n.count)], ["Threads", String(n.cpu.threads)], ["Open files", String(n.cpu.handles)], ["Up time", span(n.cpu.uptime)]];
        case "memory": return [["In use", size(n.mem.total - n.mem.free)], ["Available", size(n.mem.free)], ["Cached", size(n.mem.cached)], ["Committed", size(n.mem.promised) + " / " + size(n.mem.limit)], ["Swap", size(n.mem.swapped) + " / " + size(n.mem.swap)]];
        case "disk": return !disk ? [] : [["Active time", num(disk.active, 0, "%")], ["Response time", num(disk.wait, 1, " ms")], ["Read", rate(disk.read)], ["Write", rate(disk.write)]];
        case "net": return !net ? [] : [["Receive", rate(net.down)], ["Send", rate(net.up)]];
        case "gpu": return !n.gpu ? [] : [["Utilization", num(n.gpu.load, 0, "%")], ["Memory", num(n.gpu.used, 1, "") + " / " + num(n.gpu.total, 1, " GB")], ["Temperature", num(n.gpu.temp, 0, "°")], ["Clock", num(n.gpu.clock, 2, " GHz")]];
        }
        return [];
    }
    readonly property var small: {
        const n = now;
        if (!n) return [];
        switch (kind) {
        case "cpu": return [["Top speed", num(n.pc.top, 2, " GHz")], ["Temperature", num(n.cpu.temp, 0, "°")], ["Sockets", String(n.pc.sockets)], ["Cores", String(n.pc.cores)], ["Logical processors", String(n.pc.logical)],
            ["L1 cache", size(n.pc.cache[0])], ["L2 cache", size(n.pc.cache[1])], ["L3 cache", size(n.pc.cache[2])]];
        case "memory": return [["Used by the kernel", size(n.mem.kernel)], ["Waiting to be written", size(n.mem.dirty)]];
        case "disk": return !disk ? [] : [["Capacity", size(disk.size)], ["Used", disk.room ? size(disk.used) + " / " + size(disk.room) : "Not mounted"], ["Mounted at", disk.mounts.join(", ") || "-"], ["Kind", disk.spins ? "HDD" : device.startsWith("nvme") ? "SSD (NVMe)" : "SSD or USB"], ["Device", device]];
        case "net": return !net ? [] : [["Link speed", net.speed > 0 ? net.speed + " Mbit/s" : "-"], ["IPv4 address", net.address || "-"], ["Received", size(net.gotAll)], ["Sent", size(net.sentAll)]];
        case "gpu": return !n.gpu ? [] : [["Power", num(n.gpu.power, 0, " W")], ["Fan", num(n.gpu.fan, 0, "%")], ["Memory clock", num(n.gpu.memClock, 2, " GHz")], ["Video encode", num(n.gpu.enc, 0, "%")], ["Video decode", num(n.gpu.dec, 0, "%")], ["Driver", n.gpu.driver || "-"]];
        }
        return [];
    }
    component Card: Rectangle { radius: Math.max(Config.v.panelCorner - 8, 4); color: Config.v.cardColor }

    Column {
        id: body
        width: parent.width - 8
        spacing: 12
        Item {
            width: parent.width; height: 32
            Txt { id: title; size: 22; font.weight: Font.DemiBold; anchors.bottom: parent.bottom; text: root.words[0] }
            Txt { anchors.right: parent.right; anchors.baseline: title.baseline; width: Math.min(implicitWidth, parent.width - title.width - 20); dim: true; size: 13; text: root.words[1] }
        }
        Repeater {
            model: root.graphs
            Card {
                id: card
                required property var modelData
                required property int index
                readonly property var main: Procs.history[modelData.key] ?? []
                readonly property var other: modelData.second ? Procs.history[modelData.second] ?? [] : []
                readonly property real peak: modelData.top || Math.max(...main.slice(-Config.v.statHistory), ...other.slice(-Config.v.statHistory), 1e5)
                width: body.width
                height: Math.max((root.height - 32 - 12 - facts.height) * (root.kind === "cpu" ? 0.5 : root.graphs.length > 1 ? 0.5 : 1) - 12, 120)
                Txt { x: 14; y: 9; dim: true; size: 11; text: card.modelData.title + (card.modelData.legend ? " (" + card.modelData.legend + ")" : "") }
                Txt { anchors.right: parent.right; anchors.rightMargin: 14; y: 9; dim: true; size: 11; text: card.modelData.top ? "100%" : root.rate(card.peak) }
                Graph { x: 14; y: 30; width: parent.width - 28; height: parent.height - 40; values: card.main; highest: card.peak; line: Tint.accent }
                Graph { x: 14; y: 30; width: parent.width - 28; height: parent.height - 40; visible: !!card.modelData.second; values: card.other; highest: card.peak; line: Config.v.dimColor }
            }
        }
        Grid {          // Each core
            id: cores
            visible: root.kind === "cpu"
            readonly property int count: root.now?.cpu.cores.length ?? 0
            columns: Math.max(1, Math.min(count, body.width > 620 ? 6 : 4))
            spacing: 8
            Repeater {
                model: root.kind === "cpu" ? cores.count : 0
                Card {
                    id: core
                    required property int index
                    readonly property int rows: Math.ceil(cores.count / cores.columns)
                    width: (body.width - 8 * (cores.columns - 1)) / cores.columns
                    height: Math.max(((root.height - 32 - 24 - facts.height) * 0.5 - 12) / rows - 8, 52)
                    Txt { x: 10; y: 5; size: 10; dim: true; text: String(core.index) }
                    Txt { anchors.right: parent.right; anchors.rightMargin: 10; y: 5; size: 10; dim: true; text: Math.round(root.now?.cpu.cores[core.index] ?? 0) + "%"; font.features: ({ tnum: 1 }) }
                    Graph { x: 8; y: 20; width: parent.width - 16; height: parent.height - 26; values: Procs.history["core" + core.index] ?? []; line: Tint.accent }
                }
            }
        }
        Column {
            id: facts
            width: parent.width
            spacing: 14
            Flow {
                width: parent.width; spacing: 22
                Repeater {
                    model: root.big.length
                    Column {
                        required property int index
                        readonly property var fact: root.big[index] ?? ["", ""]
                        width: Math.max(implicitWidth, 84)
                        Txt { dim: true; size: 11; text: parent.fact[0] }
                        Txt { size: 18; text: parent.fact[1]; font.features: ({ tnum: 1 }) }
                    }
                }
            }
            Grid {
                width: parent.width
                columns: Math.max(1, Math.floor(width / 250))
                columnSpacing: 24; rowSpacing: 5
                Repeater {
                    model: root.small.length
                    Item {
                        required property int index
                        readonly property var fact: root.small[index] ?? ["", ""]
                        width: (parent.width - 24 * (parent.columns - 1)) / parent.columns; height: 18
                        Txt { id: label; dim: true; text: parent.fact[0] }
                        Txt { anchors.right: parent.right; width: Math.min(implicitWidth, parent.width - label.width - 8); text: parent.fact[1]; font.features: ({ tnum: 1 }) }
                    }
                }
            }
            Item { width: 1; height: 4 }
        }
    }
}
