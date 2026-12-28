#!/usr/bin/env python3
"""Exercise the native adapter with a fake tray host on a private session bus."""
import os
import select
import subprocess
import sys
import time

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
context = GLib.MainContext.default()
registrations = []
refusals = []
refuse = True
xml = GLib.Variant
watcher_info = Gio.DBusNodeInfo.new_for_xml("""
<node><interface name="org.kde.StatusNotifierWatcher">
  <method name="RegisterStatusNotifierItem"><arg type="s" direction="in"/></method>
</interface></node>""")


def register(connection, sender, path, interface, method, arguments, invocation):
    if refuse:
        refusals.append(sender)
        invocation.return_dbus_error("org.freedesktop.DBus.Error.UnknownMethod", "No tray here")
        return
    registrations.append((sender, arguments.unpack()[0]))
    invocation.return_value(None)


bus.register_object("/StatusNotifierWatcher", watcher_info.interfaces[0], register, None, None)


def request_name(method):
    return bus.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus",
                         "org.freedesktop.DBus", method,
                         xml("(su)", ("org.kde.StatusNotifierWatcher", 0)) if method == "RequestName"
                         else xml("(s)", ("org.kde.StatusNotifierWatcher",)),
                         None, Gio.DBusCallFlags.NONE, 2000, None)


def pump_until(predicate):
    deadline = time.monotonic() + 5
    while not predicate():
        while context.pending():
            context.iteration(False)
        if time.monotonic() > deadline:
            raise AssertionError("Timed out waiting for native tray state")
        time.sleep(0.01)


process = subprocess.Popen([sys.argv[1], sys.argv[2]], stdout=subprocess.PIPE, text=True)
try:
    pump_until(lambda: bool(select.select([process.stdout], [], [], 0)[0]))
    name = process.stdout.readline().strip()
    assert name.startswith(":"), name

    def call(path, interface, method, args=None):
        return bus.call_sync(name, path, interface, method, args, None,
                             Gio.DBusCallFlags.NONE, 2000, None).unpack()

    def property_value(key):
        return call("/StatusNotifierItem", "org.freedesktop.DBus.Properties", "Get",
                    xml("(ss)", ("org.kde.StatusNotifierItem", key)))[0]

    def registered():
        return call("/Test", "me.tawaq.TrayTest", "Registered") == (True,)

    # A panel that starts after the app still gets the item. Something that
    # owns the name but refuses the item is no tray.
    assert not registered()
    request_name("RequestName")
    pump_until(lambda: bool(refusals))
    time.sleep(0.1)
    assert not registered()
    request_name("ReleaseName")
    refuse = False
    request_name("RequestName")
    pump_until(registered)
    assert registrations[0] == (name, "/StatusNotifierItem")
    assert property_value("ItemIsMenu") is False
    assert property_value("Menu") == "/StatusNotifierItem/Menu"
    assert property_value("IconName") == os.path.splitext(os.path.basename(sys.argv[2]))[0]
    assert property_value("Status") == "Active"
    for _ in range(2):
        call("/StatusNotifierItem", "org.kde.StatusNotifierItem", "Activate", xml("(ii)", (0, 0)))
    assert call("/Test", "me.tawaq.TrayTest", "Counts") == (2, 0)

    def layout():
        return call("/StatusNotifierItem/Menu", "com.canonical.dbusmenu", "GetLayout",
                    xml("(iias)", (0, -1, [])))[1]

    def property(row, key, default=None):
        return row[1].get(key, default)

    def ids(row):
        return [child[0] for child in row[2]]

    before = layout()
    times, _, separator, show = before[2]
    assert ids(before) == [1, 7, 4, 5] and ids(times) == [2, 3]
    assert property(times, "children-display") == "submenu"
    assert property(separator, "type") == "separator"
    assert property(times[2][1], "toggle-type") == "checkmark"
    call("/StatusNotifierItem/Menu", "com.canonical.dbusmenu", "Event",
         xml("(isvu)", (3, "clicked", xml("i", 0), 0)))
    assert call("/Test", "me.tawaq.TrayTest", "Counts") == (2, 3)

    signals = []
    bus.signal_subscribe(name, "com.canonical.dbusmenu", None, "/StatusNotifierItem/Menu", None,
                         Gio.DBusSignalFlags.NONE,
                         lambda *args: signals.append((args[4], args[5].unpack())))
    call("/Test", "me.tawaq.TrayTest", "Update")
    assert property_value("Title") == "Tawaq"
    assert property_value("ToolTip")[2:] == ("Next prayer · updated", "<b>Asr</b>")
    assert property_value("Status") == "NeedsAttention"
    assert property_value("AttentionIconName") == property_value("IconName")

    # What is still there keeps its id, so a panel leaves the open menu alone.
    after = layout()
    assert ids(after) == [1, 6, 4, 5], ids(after)
    assert ids(after[2][0]) == [2, 3]
    assert property(after[2][0], "label") == "Asr in 37m"
    assert property(after[2][3], "label") == "Hide Tawaq"
    assert property(after[2][0][2][0], "enabled", True) is False
    assert property(after[2][0][2][1], "toggle-state") == 1
    pump_until(lambda: any(kind == "ItemsPropertiesUpdated" for kind, _ in signals))
    direction = call("/StatusNotifierItem/Menu", "org.freedesktop.DBus.Properties", "Get",
                     xml("(ss)", ("com.canonical.dbusmenu", "TextDirection")))[0]
    assert direction == "rtl"

    # The same menu again says nothing at all.
    time.sleep(0.1)
    while context.pending():
        context.iteration(False)
    signals.clear()
    call("/Test", "me.tawaq.TrayTest", "Update")
    time.sleep(0.2)
    while context.pending():
        context.iteration(False)
    assert signals == [], signals

    # A restarted panel must receive the existing item without creating another.
    while context.pending():
        context.iteration(False)
    before = len(registrations)
    request_name("ReleaseName")
    pump_until(lambda: not registered())
    request_name("RequestName")
    pump_until(registered)
    assert len(registrations) > before
    assert registrations[-1] == (name, "/StatusNotifierItem")
    call("/Test", "me.tawaq.TrayTest", "Destroy")
    try:
        property_value("Title")
        raise AssertionError("Destroyed tray remained exported")
    except GLib.Error:
        pass
    call("/Test", "me.tawaq.TrayTest", "Quit")
    assert process.wait(timeout=5) == 0
    print("Native tray contract passed: activation, menu selection/update, late host, refusing host, host restart, cleanup")
finally:
    if process.poll() is None:
        process.terminate()
        process.wait(timeout=5)
