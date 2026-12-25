import QtQuick
import qs.core
import qs.ui
import "../core/schema.js" as Schema

// Pick a module, then move it. Every change shows on the bar at once.
Column {
    id: root
    width: parent?.width ?? 0
    spacing: 14
    property var at: null       // [side, pill, index] of the picked module
    readonly property var sides: ["start", "center", "end"]
    readonly property var layout: Config.v.layout
    readonly property string picked: at ? layout[at[0]]?.[at[1]]?.[at[2]] ?? "" : ""
    readonly property var used: [].concat(...sides.map(s => [].concat(...layout[s])))
    readonly property int pillCount: sides.reduce((n, s) => n + layout[s].length, 0)
    function title(id) { return id.startsWith("custom:") ? id.slice(7) : Schema.modules.find(m => m[0] === id)?.[1] ?? id; }

    function edit(change) {
        const l = Schema.copy(layout), next = change(l);
        const sideOf = next ? next[0] : null, mark = next ? l[next[0]]?.[next[1]] : null;
        const spot = next ? next[2] : 0;
        for (const s of sides) l[s] = l[s].filter(p => p.length);
        at = mark && mark.length ? [sideOf, l[sideOf].indexOf(mark), spot] : null;
        Config.set("layout", l);
    }
    function move(by) {
        const [s, p, i] = at;
        edit(l => {
            const pill = l[s][p], id = pill.splice(i, 1)[0], to = i + by;
            if (to >= 0 && to <= pill.length) { pill.splice(to, 0, id); return [s, p, to]; }
            // Past the end of its pill: into the next pill, or the next side
            let ns = s, np = p + by;
            while (!l[ns][np]) {
                const k = sides.indexOf(ns) + by;
                if (k < 0 || k > 2) { pill.splice(i, 0, id); return [s, p, i]; }
                ns = sides[k];
                if (!l[ns].length) l[ns].push([]);
                np = by > 0 ? 0 : l[ns].length - 1;
            }
            const goal = l[ns][np], spot = by > 0 ? 0 : goal.length;
            goal.splice(spot, 0, id);
            return [ns, np, spot];
        });
    }
    function split() {
        const [s, p, i] = at;
        edit(l => { const rest = l[s][p].splice(i); l[s].splice(p + 1, 0, rest); return [s, p + 1, 0]; });
    }
    function send(side) {
        const [s, p, i] = at;
        edit(l => { const id = l[s][p].splice(i, 1)[0]; l[side].push([id]); return [side, l[side].length - 1, 0]; });
    }
    function remove() { const [s, p, i] = at; edit(l => { l[s][p].splice(i, 1); return null; }); }
    function insert(id) { edit(l => { if (pillCount < 12) l.end.unshift([id]); else l.end[l.end.length - 1].push(id); return null; }); }

    Repeater {
        model: root.sides
        Column {
            id: side
            required property string modelData
            width: root.width
            spacing: 6
            Txt { dim: true; text: ({ start: "Start: left, or top on a side bar", center: "Center", end: "End: right, or bottom on a side bar" })[side.modelData] }
            Flow {
                width: parent.width
                spacing: 10
                Txt { visible: !root.layout[side.modelData].length; dim: true; text: "Empty"; height: 42 }
                Repeater {
                    model: root.layout[side.modelData]
                    Rectangle {
                        id: pill
                        required property var modelData
                        required property int index
                        width: chips.width + 12; height: 42; radius: 21
                        color: Config.v.pillColor
                        border.color: Config.v.cardColor
                        Row {
                            id: chips
                            x: 6; y: 6
                            spacing: 4
                            Repeater {
                                model: pill.modelData
                                Btn {
                                    required property string modelData
                                    required property int index
                                    text: root.title(modelData)
                                    on: root.at !== null && root.at[0] === side.modelData && root.at[1] === pill.index && root.at[2] === index
                                    onClicked: root.at = on ? null : [side.modelData, pill.index, index]
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Flow {
        width: parent.width
        spacing: 6
        Txt { height: 30; text: root.picked ? "Move " + root.title(root.picked) : "Pick a module above to move it"; dim: !root.picked }
        Btn { visible: root.picked !== ""; icon: "go-previous-symbolic"; onClicked: root.move(-1) }
        Btn { visible: root.picked !== ""; icon: "go-next-symbolic"; onClicked: root.move(1) }
        Btn { visible: root.picked !== "" && root.at[2] > 0; text: "Split here"; usable: root.pillCount < 12; onClicked: root.split() }
        Repeater {
            model: root.sides
            Btn { required property string modelData; visible: root.picked !== ""; text: "Own pill: " + modelData; usable: root.pillCount < 12; onClicked: root.send(modelData) }
        }
        Btn { visible: root.picked !== ""; text: "Remove"; icon: "edit-delete-symbolic"; onClicked: root.remove() }
    }
    Txt { text: "Add"; dim: true }
    Flow {
        width: parent.width
        spacing: 6
        Repeater {
            model: Schema.modules.map(m => m[0]).concat(Config.v.custom.map(c => "custom:" + c.name)).filter(m => !root.used.includes(m))
            Btn { required property string modelData; text: root.title(modelData); icon: "list-add-symbolic"; onClicked: root.insert(modelData) }
        }
    }
    Btn { text: "Back to the default layout"; onClicked: { root.at = null; Config.reset("layout"); } }
}
