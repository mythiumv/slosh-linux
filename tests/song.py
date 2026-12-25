"""Fake music players for the tests.
song.py [name:title:status[:lag ms] ...]   status is Playing, Paused or Stopped
Reads "name Property json" or "name title json" from stdin to change one, and prints every call it gets.
A player with lag answers a call later, as browsers do."""
import json, os, sys
from gi.repository import Gio, GLib
XML = """<node><interface name='org.mpris.MediaPlayer2'><property name='Identity' type='s' access='read'/><property name='CanRaise' type='b' access='read'/><property name='CanQuit' type='b' access='read'/><property name='HasTrackList' type='b' access='read'/><property name='DesktopEntry' type='s' access='read'/><property name='SupportedUriSchemes' type='as' access='read'/><property name='SupportedMimeTypes' type='as' access='read'/></interface>
<interface name='org.mpris.MediaPlayer2.Player'><method name='Next'/><method name='Previous'/><method name='Pause'/><method name='PlayPause'/><method name='Stop'/><method name='Play'/><property name='PlaybackStatus' type='s' access='read'/><property name='Metadata' type='a{sv}' access='read'/><property name='Position' type='x' access='read'/><property name='Rate' type='d' access='read'/><property name='MinimumRate' type='d' access='read'/><property name='MaximumRate' type='d' access='read'/><property name='Volume' type='d' access='read'/><property name='CanGoNext' type='b' access='read'/><property name='CanGoPrevious' type='b' access='read'/><property name='CanPlay' type='b' access='read'/><property name='CanPause' type='b' access='read'/><property name='CanSeek' type='b' access='read'/><property name='CanControl' type='b' access='read'/></interface></node>"""
V = GLib.Variant
class Player:
    def __init__(self, spec):
        self.name, self.title, self.status, *lag = spec.split(":")
        self.lag, self.track = int(lag[0]) if lag else 0, 1
        self.p = dict(Identity=V("s", self.name.title()), CanRaise=V("b", False), CanQuit=V("b", False), HasTrackList=V("b", False), DesktopEntry=V("s", self.name),
            SupportedUriSchemes=V("as", []), SupportedMimeTypes=V("as", []), PlaybackStatus=V("s", self.status), Position=V("x", 60_000_000), Rate=V("d", 1),
            MinimumRate=V("d", 1), MaximumRate=V("d", 1), Volume=V("d", 1), Metadata=self.song(),
            **{k: V("b", True) for k in ("CanGoNext", "CanGoPrevious", "CanPlay", "CanPause", "CanSeek", "CanControl")})
        # Every player needs a connection of its own, as they all use the same path
        self.bus = Gio.DBusConnection.new_for_address_sync(Gio.dbus_address_get_for_bus_sync(Gio.BusType.SESSION),
            Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION, None, None)
        for i in Gio.DBusNodeInfo.new_for_xml(XML).interfaces:
            self.bus.register_object("/org/mpris/MediaPlayer2", i, self.called, lambda b, s, p, i, k: self.p[k], None)
        Gio.bus_own_name_on_connection(self.bus, "org.mpris.MediaPlayer2." + self.name, 0, None, None)
    def song(self):
        return V("a{sv}", {"mpris:trackid": V("o", f"/{self.name}/{self.track}"), "mpris:length": V("x", 180_000_000),
            "xesam:title": V("s", self.title if self.track == 1 else f"{self.title} {self.track}"), "xesam:artist": V("as", ["Nobody"]), **({"mpris:artUrl": V("s", os.environ["SONG_ART"])} if "SONG_ART" in os.environ else {})})
    def put(self, **new):
        self.p.update(new)
        self.bus.emit_signal(None, "/org/mpris/MediaPlayer2", "org.freedesktop.DBus.Properties", "PropertiesChanged", V("(sa{sv}as)", ("org.mpris.MediaPlayer2.Player", new, [])))
    def called(self, bus, sender, path, iface, method, args, reply):
        print(self.name, method, flush=True)
        reply.return_value(None)
        GLib.timeout_add(self.lag, self.act, method) if self.lag else self.act(method)
    def act(self, method):
        now = self.p["PlaybackStatus"].get_string()
        if method in ("Next", "Previous"):
            self.track = max(self.track + (1 if method == "Next" else -1), 1)
            self.put(Metadata=self.song())
        else: self.put(PlaybackStatus=V("s", {"Play": "Playing", "Pause": "Paused", "Stop": "Stopped"}.get(method) or ("Paused" if now == "Playing" else "Playing")))
        return False
players = {p.name: p for p in map(Player, sys.argv[1:] or ["fake:Test song:Playing"])}
def said(source, cond):
    line = sys.stdin.readline()
    if not line: loop.quit(); return False
    name, key, value = line.split(None, 2); value = json.loads(value)
    if key == "title": players[name].title = value; players[name].put(Metadata=players[name].song()); return True
    players[name].put(**{key: V("b" if isinstance(value, bool) else "s", value)})
    return True
GLib.io_add_watch(GLib.IOChannel.unix_new(0), GLib.PRIORITY_DEFAULT, GLib.IOCondition.IN, said)
loop = GLib.MainLoop()
loop.run()
