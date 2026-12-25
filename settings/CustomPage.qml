import QtQuick
import qs.core
import qs.ui
import "../core/schema.js" as Schema

Column {
    id: root
    width: parent?.width ?? 0
    spacing: 12
    function change(i, key, value) {
        const all = Schema.copy(Config.v.custom), old = all[i].name;
        if (key === "name") {
            value = value.trim();
            if (!value || all.some((c, k) => k !== i && c.name === value)) return;
        }
        all[i][key] = value;
        if (key === "name") {       // Keep its place on the bar
            const l = JSON.parse(Config.layoutText.split(JSON.stringify("custom:" + old)).join(JSON.stringify("custom:" + value)));
            Config.set("custom", all);
            Config.set("layout", l);
        } else Config.set("custom", all);
    }
    function remove(i) {
        const all = Schema.copy(Config.v.custom), id = "custom:" + all[i].name, l = Schema.copy(Config.v.layout);
        all.splice(i, 1);
        for (const s in l) l[s] = l[s].map(p => p.filter(m => m !== id));
        Config.set("layout", l);
        Config.set("custom", all);
    }
    function create() {
        let n = 1;
        while (Config.v.custom.some(c => c.name === "module " + n)) n++;
        const l = Schema.copy(Config.v.layout), id = "custom:module " + n;
        if (l.end.length) l.end[0].unshift(id); else l.end.push([id]);
        Config.set("custom", Config.v.custom.concat([{ name: "module " + n, icon: "", command: "uname -r", every: 60 }]));
        Config.set("layout", l);
    }
    Txt { dim: true; width: parent.width; wrapMode: Text.WordWrap; text: "Shows the first line a command prints, and runs your commands on click and scroll. Commands run in sh as you." }
    Repeater {
        // Only the count, so typing does not rebuild the fields
        model: Config.v.custom.length
        Rectangle {
            id: card
            required property int index
            readonly property var spec: Config.v.custom[index] ?? ({})
            width: root.width; height: fields.height + 24; radius: 16
            color: "transparent"
            border.color: Config.v.cardColor
            Column {
                id: fields
                x: 14; y: 12
                width: parent.width - 28
                spacing: 6
                Repeater {
                    model: [["name", "Name", ""], ["icon", "Icon", "Icon name, may be empty"], ["command", "Command", "Prints the text"], ["every", "Every, in seconds", ""],
                        ["left", "On click", "Command"], ["middle", "On middle click", "Command"], ["right", "On right click", "Command"], ["up", "On scroll up", "Command"], ["down", "On scroll down", "Command"]]
                    Item {
                        id: one
                        required property var modelData
                        width: fields.width; height: 32
                        Txt { text: one.modelData[1]; anchors.verticalCenter: parent.verticalCenter }
                        Field {
                            anchors.right: parent.right
                            width: Math.min(parent.width - 150, 420)
                            hint: one.modelData[2]
                            value: String(card.spec[one.modelData[0]] ?? "")
                            onEdited: t => {
                                if (one.modelData[0] === "every") root.change(card.index, "every", Math.max(parseInt(t) || 10, 1));
                                else root.change(card.index, one.modelData[0], t);
                                input.text = value;
                            }
                        }
                    }
                }
                Btn { text: "Delete"; icon: "edit-delete-symbolic"; onClicked: root.remove(card.index) }
            }
        }
    }
    Btn { text: "Add a module"; icon: "list-add-symbolic"; onClicked: root.create() }
}
