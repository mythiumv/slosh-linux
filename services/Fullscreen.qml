pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TM

// Whether the window you are in covers the whole screen, as games and films do, and bringing an app to the front
Singleton {
    readonly property bool on: serial >= 0 && tm.activeTask.valid && tm.data(tm.activeTask, TM.AbstractTasksModel.IsFullScreen) === true
    property int serial: 0
    function current() { return tm.activeTask.valid ? String(tm.data(tm.activeTask, TM.AbstractTasksModel.WinIdList)) : ""; }
    // By its process, or else by any of its names. The window that asks for attention, or the one used last. False without one.
    function raise(names, pid) {
        const rows = Array.from({ length: tm.count }, (_, i) => tm.index(i, 0)), get = (at, role) => tm.data(at, TM.AbstractTasksModel[role]);
        const id = at => (/applications:(.+)\.desktop/.exec(String(get(at, "LauncherUrlWithoutIcon") ?? "")) ?? [])[1];
        const wanted = names.filter(n => n).map(n => n.toLowerCase().replace(/\.desktop$/, ""));
        let mine = rows.filter(at => pid > 1 && get(at, "AppPid") === pid);
        if (!mine.length) mine = rows.filter(at => [id(at), get(at, "AppId"), get(at, "AppName")].some(n => n && wanted.includes(String(n).toLowerCase().replace(/\.desktop$/, ""))));
        if (!mine.length) return false;
        const asking = mine.find(at => get(at, "IsDemandingAttention"));
        if (!asking && mine.some(at => get(at, "IsActive"))) return true;
        tm.requestActivate(asking ?? mine.reduce((a, b) => (get(b, "LastActivated") ?? 0) > (get(a, "LastActivated") ?? 0) ? b : a));
        return true;
    }
    TM.TasksModel { id: tm; groupMode: TM.TasksModel.GroupDisabled; onDataChanged: serial++; onActiveTaskChanged: serial++ }
}
