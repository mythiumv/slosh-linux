pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The accent, which can come from the wallpaper or the album art.
Singleton {
    id: root
    property string wallpaper: ""
    readonly property string source: Config.v.accentSource
    readonly property color accent: {
        if (source === "fixed" || !picker.colors.length) return Config.v.accent;
        let best = picker.colors[0], score = -1;
        for (const c of picker.colors) {
            const s = c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.55));
            if (s > score) { score = s; best = c; }
        }
        // Light enough to read on a dark pill, dark enough on a light one
        const dark = Qt.color(Config.v.pillColor).hslLightness < 0.5;
        const l = dark ? Math.max(best.hslLightness, 0.6) : Math.min(best.hslLightness, 0.4);
        return Qt.hsla(Math.max(best.hslHue, 0), Math.min(best.hslSaturation * Config.v.accentVivid, 1), l, 1);
    }
    ColorQuantizer {
        id: picker
        depth: 4
        rescaleSize: 64
        source: root.source === "wallpaper" ? root.wallpaper : root.source === "album art" ? Media.art : ""
    }
    Process { id: finder; stdout: StdioCollector { onStreamFinished: root.wallpaper = text ? "file://" + text.split("/").map(encodeURIComponent).join("/") : "" } }
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/plasma-org.kde.plasma.desktop-appletsrc"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const found = /^Image=(.+)$/m.exec(text());
            if (!found) return;
            const p = found[1].trim();
            // Plasma's own wallpapers are folders with a picture for each size
            finder.command = ["sh", "-c", 'p=$1; [ ! -d "$p" ] || { d=$p/contents/images; p=$d/$(ls "$d" | sort -n | tail -1); }; printf %s "$p"', "sh", p.startsWith("file://") ? decodeURIComponent(p.slice(7)) : p];
            finder.running = true;
        }
    }
}
