import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.bar

import org.kde.taskmanager as TM
Target {
    readonly property string words: tm.activeTask.valid ? String(tm.data(tm.activeTask, Qt.DisplayRole) ?? "") : ""
    place: "title"
    tip: words
    blobbed: words !== ""
    implicitWidth: words && !bar.upright ? Math.min(label.implicitWidth, Config.v.titleWidth * 2) + 16 : 0
    implicitHeight: implicitWidth ? 28 : 0
    Txt { id: label; anchors.centerIn: parent; width: parent.width - 16; text: parent.words }
    TM.TasksModel { id: tm; groupMode: TM.TasksModel.GroupDisabled }
}
