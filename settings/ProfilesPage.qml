import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../core/schema.js" as Schema

Column {
    id: root
    width: parent?.width ?? 0
    spacing: 14
    property string said: ""
    property string sure: ""
    property string told: ""
    property var old: null      // The look from before the last melt
    readonly property var look: code.input.text ? Config.readLook(code.input.text) : null
    Txt { dim: true; width: parent.width; wrapMode: Text.WordWrap; text: "A profile is a full copy of your settings. Switch between them any time; Undo brings back what you had." }
    Row {
        spacing: 6
        Field { id: name; hint: "Name"; live: true }
        Btn { text: "Save current settings"; onClicked: { Config.saveProfile(name.input.text); name.input.text = ""; } }
    }
    Repeater {
        model: Config.profiles
        Item {
            id: line
            required property string modelData
            width: root.width; height: 34
            Txt { text: line.modelData + (Config.profile === line.modelData ? "  (last used)" : ""); size: 13; anchors.verticalCenter: parent.verticalCenter }
            Row {
                anchors.right: parent.right; spacing: 6
                Btn { text: "Use"; onClicked: Config.loadProfile(line.modelData) }
                Btn { text: "Overwrite"; onClicked: Config.saveProfile(line.modelData) }
                Btn { text: root.sure === line.modelData ? "Really delete?" : "Delete"; onClicked: { if (root.sure === line.modelData) { Config.deleteProfile(line.modelData); root.sure = ""; } else root.sure = line.modelData; } }
            }
        }
    }
    Txt { text: "Share your look"; size: 15; font.weight: Font.DemiBold }
    Txt { dim: true; width: parent.width; wrapMode: Text.WordWrap; text: "Colors, shapes, motion and the bar's layout as one short code. No commands, apps, places or folders are in it." }
    Row {
        spacing: 6
        Btn { text: "Copy my look"; icon: "edit-copy-symbolic"; onClicked: { Quickshell.clipboardText = Config.lookCode(); root.told = "Copied. Paste it to a friend."; } }
        Field { id: code; hint: "Paste a look here"; live: true; width: 260; onEdited: root.told = "" }
        Btn { visible: root.old !== null; text: "Bring back my old look"; usable: Ui.melt === 0; onClicked: { const was = root.old; Ui.meltInto(() => Config.wear(was)); root.old = null; root.told = ""; } }
    }
    Loader { active: root.look !== null; visible: active; width: parent.width; sourceComponent: LookCard { look: root.look ?? ({}) } }
    Row {
        visible: root.look !== null; spacing: 6
        Btn { text: "Melt into it"; on: true; usable: Ui.melt === 0; onClicked: { const next = root.look; root.old = Schema.lookOf(Config.v); code.input.text = ""; Ui.meltInto(() => Config.wear(next)); } }
        Btn { text: "Cancel"; onClicked: code.input.text = "" }
    }
    Txt { visible: text !== ""; text: root.told || (code.input.text !== "" && !root.look ? "This is not a whole look. Copy all of it, from slosh: to the end." : ""); dim: true; width: parent.width; wrapMode: Text.WordWrap }
    Txt { text: "All settings"; size: 15; font.weight: Font.DemiBold }
    Row {
        spacing: 6
        Btn { text: "Copy settings to share"; icon: "edit-copy-symbolic"; onClicked: { Quickshell.clipboardText = Config.exportText(); root.said = "Copied. Check it for private commands before you post it."; } }
        Btn { text: "Import from clipboard"; icon: "edit-paste-symbolic"; onClicked: root.said = Config.importText(Quickshell.clipboardText) ? "Imported. Commands in it were left out." : Config.problem }
        Btn { text: root.sure === "all" ? "Really reset everything?" : "Reset everything"; onClicked: { if (root.sure === "all") { Config.resetAll(); root.sure = ""; } else root.sure = "all"; } }
    }
    Txt { text: root.said; dim: true; width: parent.width; wrapMode: Text.WordWrap }
    Txt { text: "Saved in " + Config.dir; dim: true; size: 11 }
}
