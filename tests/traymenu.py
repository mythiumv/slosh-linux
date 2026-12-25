"""A tray icon whose menu has everything a menu can have. Prints what is clicked."""
import os
from gi.repository import Gio, GLib
V = GLib.Variant
XML = """<node><interface name="org.kde.StatusNotifierItem">
<property name="Category" type="s" access="read"/><property name="Id" type="s" access="read"/><property name="Title" type="s" access="read"/><property name="Status" type="s" access="read"/>
<property name="IconName" type="s" access="read"/><property name="Menu" type="o" access="read"/><property name="ItemIsMenu" type="b" access="read"/></interface>
<interface name="com.canonical.dbusmenu"><property name="Version" type="u" access="read"/><property name="Status" type="s" access="read"/>
<method name="GetLayout"><arg type="i" direction="in"/><arg type="i" direction="in"/><arg type="as" direction="in"/><arg type="u" direction="out"/><arg type="(ia{sv}av)" direction="out"/></method>
<method name="GetGroupProperties"><arg type="ai" direction="in"/><arg type="as" direction="in"/><arg type="a(ia{sv})" direction="out"/></method>
<method name="Event"><arg type="i" direction="in"/><arg type="s" direction="in"/><arg type="v" direction="in"/><arg type="u" direction="in"/></method>
<method name="AboutToShow"><arg type="i" direction="in"/><arg type="b" direction="out"/></method>
<signal name="LayoutUpdated"><arg type="u"/><arg type="i"/></signal><signal name="ItemsPropertiesUpdated"><arg type="a(ia{sv})"/><arg type="a(ias)"/></signal></interface></node>"""
S, B, I = (lambda t: V("s", t)), (lambda t: V("b", t)), (lambda t: V("i", t))
ITEMS = {0: {"children-display": S("submenu")}, 1: {"label": S("_Show & go")}, 2: {"label": S("Notify"), "toggle-type": S("checkmark"), "toggle-state": I(1)}, 3: {"label": S("Not now"), "enabled": B(False)},
    4: {"type": S("separator")}, 5: {"label": S("Status"), "children-display": S("submenu")}, 6: {"label": S("Quit"), "icon-name": S("application-exit")},
    7: {"label": S("Away"), "toggle-type": S("radio"), "toggle-state": I(1)}, 8: {"label": S("Busy"), "toggle-type": S("radio"), "toggle-state": I(0)}, 9: {"label": S("More"), "children-display": S("submenu")}, 10: {"label": S("Deep")}}
KIDS = {0: [1, 2, 3, 4, 5, 4, 6], 5: [7, 8, 9], 9: [10]}
def layout(i, depth): return (i, ITEMS[i], [V("(ia{sv}av)", layout(k, depth - 1)) for k in KIDS.get(i, [])] if depth else [])
def called(bus, sender, path, iface, method, args, reply):
    a = args.unpack()
    if method == "GetLayout": reply.return_value(V("(u(ia{sv}av))", (1, layout(a[0], a[1]))))
    elif method == "GetGroupProperties": reply.return_value(V("(a(ia{sv}))", ([(i, ITEMS[i]) for i in a[0] or ITEMS],)))
    elif method == "AboutToShow": reply.return_value(V("(b)", (False,)))
    else:
        reply.return_value(None)
        if a[1] == "clicked":
            print("did", ITEMS[a[0]]["label"].get_string(), flush=True)
            if a[0] == 2:
                ITEMS[2]["toggle-state"] = I(1 - ITEMS[2]["toggle-state"].get_int32())
                bus.emit_signal(None, "/Menu", "com.canonical.dbusmenu", "ItemsPropertiesUpdated", V("(a(ia{sv})a(ias))", ([(2, ITEMS[2])], [])))
PROPS = {"Category": S("ApplicationStatus"), "Id": S("menus"), "Title": S("Menus"), "IconName": S("mail-unread"), "Menu": V("o", "/Menu"), "ItemIsMenu": B(False), "Version": V("u", 3)}
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
sni, menu = Gio.DBusNodeInfo.new_for_xml(XML).interfaces
get = lambda b, s, p, i, k: S("Active" if "Notifier" in i else "normal") if k == "Status" else PROPS[k]
bus.register_object("/StatusNotifierItem", sni, None, get, None); bus.register_object("/Menu", menu, called, get, None)
name = f"org.kde.StatusNotifierItem-{os.getpid()}-1"
def owned(*_): bus.call("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.kde.StatusNotifierWatcher", "RegisterStatusNotifierItem", V("(s)", (name,)), None, 0, -1, None, None)
Gio.bus_own_name_on_connection(bus, name, 0, owned, None)
GLib.MainLoop().run()
