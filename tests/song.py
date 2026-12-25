"""A fake music player for tests/extras.py"""
from gi.repository import Gio, GLib
XML = """<node><interface name='org.mpris.MediaPlayer2'><property name='Identity' type='s' access='read'/><property name='CanRaise' type='b' access='read'/><property name='CanQuit' type='b' access='read'/><property name='HasTrackList' type='b' access='read'/><property name='DesktopEntry' type='s' access='read'/><property name='SupportedUriSchemes' type='as' access='read'/><property name='SupportedMimeTypes' type='as' access='read'/></interface>
<interface name='org.mpris.MediaPlayer2.Player'><property name='PlaybackStatus' type='s' access='read'/><property name='Metadata' type='a{sv}' access='read'/><property name='Position' type='x' access='read'/><property name='Rate' type='d' access='read'/><property name='MinimumRate' type='d' access='read'/><property name='MaximumRate' type='d' access='read'/><property name='Volume' type='d' access='read'/><property name='CanGoNext' type='b' access='read'/><property name='CanGoPrevious' type='b' access='read'/><property name='CanPlay' type='b' access='read'/><property name='CanPause' type='b' access='read'/><property name='CanSeek' type='b' access='read'/><property name='CanControl' type='b' access='read'/></interface></node>"""
V = GLib.Variant
P = dict(Identity=V("s", "Fake"), CanRaise=V("b", False), CanQuit=V("b", False), HasTrackList=V("b", False), DesktopEntry=V("s", "fake"), SupportedUriSchemes=V("as", []), SupportedMimeTypes=V("as", []),
    PlaybackStatus=V("s", "Playing"), Position=V("x", 60_000_000), Rate=V("d", 1), MinimumRate=V("d", 1), MaximumRate=V("d", 1), Volume=V("d", 1),
    Metadata=V("a{sv}", {"mpris:trackid": V("o", "/one"), "mpris:length": V("x", 180_000_000), "xesam:title": V("s", "Test song"), "xesam:artist": V("as", ["Nobody"])}),
    **{k: V("b", True) for k in ("CanGoNext", "CanGoPrevious", "CanPlay", "CanPause", "CanSeek", "CanControl")})
def ready(bus, name):
    for i in Gio.DBusNodeInfo.new_for_xml(XML).interfaces:
        bus.register_object("/org/mpris/MediaPlayer2", i, None, lambda b, s, p, i, k: P[k], None)
Gio.bus_own_name(Gio.BusType.SESSION, "org.mpris.MediaPlayer2.fake", 0, ready, None, None)
GLib.MainLoop().run()
