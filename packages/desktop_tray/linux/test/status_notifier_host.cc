// Native contract harness: real SNI and dbusmenu exports on a private test bus.
#include <gio/gio.h>

#include <cstdio>
#include <memory>

#include "../status_notifier_item.h"
#include "../tray_menu.h"

struct State {
  std::unique_ptr<StatusNotifierItem> tray;
  std::unique_ptr<TrayMenu> menu;
  std::string icon;
  GMainLoop* loop;
  int activations = 0;
  int selected = 0;
};

static TrayMenuRow Row(int id, const char* type, const char* label) {
  TrayMenuRow row;
  row.id = id;
  row.type = type;
  row.label = label;
  return row;
}

// The menu before and after a minute in which a row went away, one came in
// above it and the others changed their text.
static std::vector<TrayMenuRow> Rows(bool updated) {
  TrayMenuRow times =
      Row(1, "submenu", updated ? "Asr in 37m" : "Asr in 38m");
  times.children = {Row(2, "normal", "Asr 2:53"), Row(3, "checkbox", "Mute")};
  times.children[0].disabled = updated;
  times.children[1].checked = updated;
  TrayMenuRow show = Row(5, "normal", updated ? "Hide Tawaq" : "Show Tawaq");
  if (updated)
    return {times, Row(6, "normal", "Log Asr"), Row(4, "separator", ""), show};
  return {times, Row(7, "normal", "Gone"), Row(4, "separator", ""), show};
}

static void Control(GDBusConnection*, const gchar*, const gchar*, const gchar*,
                    const gchar* method, GVariant*, GDBusMethodInvocation* call,
                    gpointer data) {
  auto* state = static_cast<State*>(data);
  if (g_str_equal(method, "Counts")) {
    g_dbus_method_invocation_return_value(
        call, g_variant_new("(ii)", state->activations, state->selected));
    return;
  }
  if (g_str_equal(method, "Registered")) {
    g_dbus_method_invocation_return_value(
        call, g_variant_new("(b)", state->tray->IsRegistered()));
    return;
  }
  if (g_str_equal(method, "Update")) {
    GError* error = nullptr;
    state->tray->SetToolTip("Next prayer · updated", "<b>Asr</b>");
    state->tray->SetIcon(state->icon.c_str(), true, &error);
    state->menu->Update(Rows(true), true);
  } else if (g_str_equal(method, "Destroy")) {
    state->tray.reset();
    state->menu.reset();
  } else if (g_str_equal(method, "Quit")) {
    g_main_loop_quit(state->loop);
  }
  g_dbus_method_invocation_return_value(call, nullptr);
}

int main(int argc, char** argv) {
  if (argc < 2) return 1;
  State state;
  state.icon = argv[1];
  state.loop = g_main_loop_new(nullptr, FALSE);
  state.menu = std::make_unique<TrayMenu>([&](int id) { state.selected = id; });
  state.menu->Update(Rows(false), false);
  state.tray =
      std::make_unique<StatusNotifierItem>([&]() { state.activations++; });
  g_autoptr(GError) error = nullptr;
  if (!state.tray->Start(argv[1], false, &error)) {
    g_printerr("%s\n", error->message);
    return 1;
  }
  g_autoptr(GDBusConnection) bus =
      g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr);
  g_autoptr(GDBusNodeInfo) info = g_dbus_node_info_new_for_xml(R"(
    <node><interface name="me.tawaq.TrayTest">
      <method name="Counts"><arg type="i" direction="out"/><arg type="i" direction="out"/></method>
      <method name="Registered"><arg type="b" direction="out"/></method>
      <method name="Update"/><method name="Destroy"/><method name="Quit"/>
    </interface></node>)",
                                                               nullptr);
  const GDBusInterfaceVTable table = {Control, nullptr, nullptr, {nullptr}};
  g_dbus_connection_register_object(bus, "/Test", info->interfaces[0], &table,
                                    &state, nullptr, nullptr);
  g_print("%s\n", g_dbus_connection_get_unique_name(bus));
  fflush(stdout);
  g_main_loop_run(state.loop);
  g_dbus_connection_flush_sync(bus, nullptr, nullptr);
  g_main_loop_unref(state.loop);
  return 0;
}
