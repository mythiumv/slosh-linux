pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TM

// Whether the window you are in covers the whole screen, as games and films do
Singleton {
    readonly property bool on: serial >= 0 && tm.activeTask.valid && tm.data(tm.activeTask, TM.AbstractTasksModel.IsFullScreen) === true
    property int serial: 0
    TM.TasksModel { id: tm; groupMode: TM.TasksModel.GroupDisabled; onDataChanged: serial++; onActiveTaskChanged: serial++ }
}
