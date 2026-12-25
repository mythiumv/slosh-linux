import QtQuick
import Quickshell
import qs.core
import qs.ui

Column {
    id: root
    width: parent?.width ?? 0
    spacing: 14
    property string said: ""
    property string sure: ""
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
    Row {
        spacing: 6
        Btn { text: "Copy settings to share"; icon: "edit-copy-symbolic"; onClicked: { Quickshell.clipboardText = Config.exportText(); root.said = "Copied. Check it for private commands before you post it."; } }
        Btn { text: "Import from clipboard"; icon: "edit-paste-symbolic"; onClicked: root.said = Config.importText(Quickshell.clipboardText) ? "Imported. Commands in it were left out." : Config.problem }
        Btn { text: root.sure === "all" ? "Really reset everything?" : "Reset everything"; onClicked: { if (root.sure === "all") { Config.resetAll(); root.sure = ""; } else root.sure = "all"; } }
    }
    Txt { text: root.said; dim: true; width: parent.width; wrapMode: Text.WordWrap }
    Txt { text: "Saved in " + Config.dir; dim: true; size: 11 }
}
