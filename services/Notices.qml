pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.core

// Desktop notifications. Only takes over when nothing else shows them, which
// on Plasma means when its panel is gone.
Singleton {
    id: root
    property var shown: []      // Newest first
    function drop(n) { shown = shown.filter(x => x !== n); }
    LazyLoader {
        active: Config.v.notices
        NotificationServer {
            bodySupported: true
            actionsSupported: true
            imageSupported: true
            onNotification: n => {
                const urgent = n.urgency === NotificationUrgency.Critical;
                if (Config.v.noticeQuiet && !urgent) return;
                n.tracked = true;
                n.closed.connect(() => root.drop(n));
                // An app may update one that is still on screen
                root.shown = [n].concat(root.shown.filter(x => x !== n && x.id !== n.id));
                for (const old of root.shown.slice(Config.v.noticeMax)) old.expire();
            }
        }
    }
}
