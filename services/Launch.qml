pragma Singleton
import QtQuick
import Quickshell

// Starts apps in a systemd scope of their own. Inside Slosh's they would end
// whenever Slosh restarts or crashes.
Singleton {
    // MALLOC_CONF has Slosh give memory back (see install.sh), and is not for others
    readonly property string script: 'unit=$1; shift; unset MALLOC_CONF
if [ -S "$XDG_RUNTIME_DIR/systemd/private" ] && command -v systemd-run >/dev/null; then
    exec systemd-run --user --scope --quiet --collect --slice=app.slice --unit="$unit" -- "$@"
fi
exec "$@"'
    function run(args, id, folder) {
        // The name KDE uses too, so it is known which app it is
        const name = "app-" + (id || args[0].split("/").pop()).replace(/[^\w.]/g, "_") + "-" + Date.now().toString(36) + Math.floor(Math.random() * 1e6) + ".scope";
        const what = { command: ["sh", "-c", script, "sh", name].concat(args) };
        if (folder) what.workingDirectory = folder;
        Quickshell.execDetached(what);
    }
    function shell(command, id) { run(["sh", "-c", command], id || "command"); }
    // A desktop entry, or one of its actions with the entry it belongs to
    function open(entry, owner) {
        const app = owner ?? entry, args = Array.from(entry.command);
        if (!args.length) { entry.execute(); return; }
        run(app.runInTerminal ? ["konsole", "-e"].concat(args) : args, app.id, app.workingDirectory);
    }
}
