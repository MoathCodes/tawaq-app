// Linux StatusNotifierItem activation with a dbusmenu context menu.

#include "include/desktop_tray/desktop_tray_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gio/gio.h>

#include <cstring>
#include <memory>
#include <vector>

#include "status_notifier_item.h"
#include "tray_menu.h"

// ----- GObject boilerplate --------------------------------------------------

#define DESKTOP_TRAY_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), desktop_tray_plugin_get_type(), \
                              DesktopTrayPlugin))

struct _DesktopTrayPlugin {
  GObject parent_instance;
  FlPluginRegistrar* registrar;
  FlMethodChannel* channel;
};

G_DEFINE_TYPE(DesktopTrayPlugin, desktop_tray_plugin, g_object_get_type())

// ----- Global state (one tray per process) ----------------------------------

static DesktopTrayPlugin* g_plugin = nullptr;

static std::unique_ptr<StatusNotifierItem> g_item;
static std::unique_ptr<TrayMenu> g_menu;

// ----- Menu helpers ---------------------------------------------------------

static void on_menu_item_select(int id) {
  if (g_plugin == nullptr) return;
  g_autoptr(FlValue) data = fl_value_new_map();
  fl_value_set_string_take(data, "id", fl_value_new_int(id));
  fl_method_channel_invoke_method(g_plugin->channel,
                                  "onTrayMenuItemClick", data,
                                  nullptr, nullptr, nullptr);
}

static std::vector<TrayMenuRow> read_rows(FlValue* menu) {
  std::vector<TrayMenuRow> rows;
  FlValue* items = fl_value_lookup_string(menu, "items");
  const size_t length = fl_value_get_length(items);
  for (size_t i = 0; i < length; i++) {
    FlValue* item = fl_value_get_list_value(items, i);
    TrayMenuRow row;
    row.id = fl_value_get_int(fl_value_lookup_string(item, "id"));
    row.type = fl_value_get_string(fl_value_lookup_string(item, "type"));
    row.label = fl_value_get_string(fl_value_lookup_string(item, "label"));
    row.disabled = fl_value_get_bool(fl_value_lookup_string(item, "disabled"));
    FlValue* checked = fl_value_lookup_string(item, "checked");
    row.checked = checked != nullptr && fl_value_get_bool(checked);
    FlValue* submenu = fl_value_lookup_string(item, "submenu");
    if (submenu != nullptr) row.children = read_rows(submenu);
    rows.push_back(std::move(row));
  }
  return rows;
}

static void ensure_menu() {
  if (g_menu == nullptr) g_menu = std::make_unique<TrayMenu>(on_menu_item_select);
}

static void destroy_tray() {
  g_item.reset();
  g_menu.reset();
}

// ----- Method-channel handlers ----------------------------------------------

static FlMethodResponse* handle_check_available(FlValue* /*args*/) {
  return FL_METHOD_RESPONSE(fl_method_success_response_new(
      fl_value_new_bool(g_item != nullptr ? g_item->IsRegistered()
                                          : StatusNotifierItem::IsAvailable())));
}

static FlMethodResponse* handle_destroy(FlValue* /*args*/) {
  destroy_tray();
  return FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
}

static FlMethodResponse* handle_set_icon(FlValue* args) {
  const char* path = fl_value_get_string(fl_value_lookup_string(args, "iconPath"));
  const bool attention =
      fl_value_get_bool(fl_value_lookup_string(args, "needsAttention"));
  g_autoptr(GError) error = nullptr;
  if (g_item == nullptr) {
    ensure_menu();
    auto item = std::make_unique<StatusNotifierItem>([]() {
      if (g_plugin != nullptr) {
        // SNI supplies activation, not physical down/up events. Map it to the
        // established completion callback so a single click activates once.
        fl_method_channel_invoke_method(g_plugin->channel, "onTrayIconMouseUp",
                                        nullptr, nullptr, nullptr, nullptr);
      }
    });
    if (!item->Start(path, attention, &error)) {
      return FL_METHOD_RESPONSE(fl_method_error_response_new(
          "TRAY_UNAVAILABLE", error->message, nullptr));
    }
    g_item = std::move(item);
  } else if (!g_item->SetIcon(path, attention, &error)) {
    return FL_METHOD_RESPONSE(fl_method_error_response_new(
        "ICON_LOAD_FAILED", error->message, nullptr));
  }
  return FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
}

static FlMethodResponse* handle_set_tooltip(FlValue* args) {
  if (g_item != nullptr) {
    g_item->SetToolTip(
        fl_value_get_string(fl_value_lookup_string(args, "toolTip")),
        fl_value_get_string(fl_value_lookup_string(args, "description")));
  }
  return FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
}

static FlMethodResponse* handle_set_context_menu(FlValue* args) {
  ensure_menu();
  FlValue* menu = fl_value_lookup_string(args, "menu");
  g_menu->Update(read_rows(menu),
                 fl_value_get_bool(fl_value_lookup_string(menu, "rtl")));
  return FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
}

static FlMethodResponse* handle_pop_up_context_menu(FlValue* /*args*/) {
  return FL_METHOD_RESPONSE(
      fl_method_success_response_new(fl_value_new_bool(true)));
}

// ----- Plugin plumbing ------------------------------------------------------

static void desktop_tray_plugin_handle_method_call(
    DesktopTrayPlugin* /*self*/,
    FlMethodCall* method_call) {
  g_autoptr(FlMethodResponse) response = nullptr;

  const gchar* method = fl_method_call_get_name(method_call);
  FlValue* args       = fl_method_call_get_args(method_call);

  if (strcmp(method, "checkAvailable") == 0) {
    response = handle_check_available(args);
  } else if (strcmp(method, "destroy") == 0) {
    response = handle_destroy(args);
  } else if (strcmp(method, "setIcon") == 0) {
    response = handle_set_icon(args);
  } else if (strcmp(method, "setToolTip") == 0) {
    response = handle_set_tooltip(args);
  } else if (strcmp(method, "setContextMenu") == 0) {
    response = handle_set_context_menu(args);
  } else if (strcmp(method, "popUpContextMenu") == 0) {
    response = handle_pop_up_context_menu(args);
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  fl_method_call_respond(method_call, response, nullptr);
}

static void desktop_tray_plugin_dispose(GObject* object) {
  DesktopTrayPlugin* self = DESKTOP_TRAY_PLUGIN(object);
  if (g_plugin == self) {
    destroy_tray();
    g_plugin = nullptr;
  }
  g_clear_object(&self->channel);
  g_clear_object(&self->registrar);
  G_OBJECT_CLASS(desktop_tray_plugin_parent_class)->dispose(object);
}

static void desktop_tray_plugin_class_init(DesktopTrayPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = desktop_tray_plugin_dispose;
}

static void desktop_tray_plugin_init(DesktopTrayPlugin* /*self*/) {}

static void method_call_cb(FlMethodChannel* /*channel*/,
                            FlMethodCall* method_call,
                            gpointer user_data) {
  DesktopTrayPlugin* plugin = DESKTOP_TRAY_PLUGIN(user_data);
  desktop_tray_plugin_handle_method_call(plugin, method_call);
}

void desktop_tray_plugin_register_with_registrar(
    FlPluginRegistrar* registrar) {
  DesktopTrayPlugin* plugin = DESKTOP_TRAY_PLUGIN(
      g_object_new(desktop_tray_plugin_get_type(), nullptr));

  plugin->registrar = FL_PLUGIN_REGISTRAR(g_object_ref(registrar));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  plugin->channel = fl_method_channel_new(
      fl_plugin_registrar_get_messenger(registrar),
      "desktop_tray", FL_METHOD_CODEC(codec));

  fl_method_channel_set_method_call_handler(
      plugin->channel, method_call_cb,
      g_object_ref(plugin), g_object_unref);

  g_plugin = plugin;

  g_object_unref(plugin);
}

