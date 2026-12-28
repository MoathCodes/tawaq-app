#include "tray_menu.h"

#include <libdbusmenu-glib/client.h>

#include <algorithm>
#include <utility>

namespace {
// dbusmenu_menuitem_child_find() never finds anything: its loop ends at once.
DbusmenuMenuitem* FindChild(DbusmenuMenuitem* parent, int id) {
  for (GList* it = dbusmenu_menuitem_get_children(parent); it != nullptr;
       it = it->next) {
    auto* child = DBUSMENU_MENUITEM(it->data);
    if (dbusmenu_menuitem_get_id(child) == id) return child;
  }
  return nullptr;
}
}  // namespace

TrayMenu::TrayMenu(std::function<void(int)> select)
    : select_(std::move(select)),
      server_(dbusmenu_server_new("/StatusNotifierItem/Menu")),
      root_(dbusmenu_menuitem_new_with_id(0)) {
  dbusmenu_server_set_root(server_, root_);
}

TrayMenu::~TrayMenu() {
  // The panel may still hold a call into a row while the export goes away.
  Merge(root_, {});
  g_object_unref(server_);
  g_object_unref(root_);
}

void TrayMenu::Update(const std::vector<TrayMenuRow>& rows, bool rtl) {
  dbusmenu_server_set_text_direction(
      server_, rtl ? DBUSMENU_TEXT_DIRECTION_RTL : DBUSMENU_TEXT_DIRECTION_LTR);
  Merge(root_, rows);
}

void TrayMenu::Merge(DbusmenuMenuitem* parent,
                     const std::vector<TrayMenuRow>& rows) {
  g_autoptr(GList) old = g_list_copy(dbusmenu_menuitem_get_children(parent));
  for (GList* it = old; it != nullptr; it = it->next) {
    auto* item = DBUSMENU_MENUITEM(it->data);
    const int id = dbusmenu_menuitem_get_id(item);
    const bool kept =
        std::any_of(rows.begin(), rows.end(),
                    [id](const TrayMenuRow& row) { return row.id == id; });
    if (kept) continue;
    g_signal_handlers_disconnect_by_data(item, this);
    Merge(item, {});
    dbusmenu_menuitem_child_delete(parent, item);
  }

  guint position = 0;
  for (const TrayMenuRow& row : rows) {
    DbusmenuMenuitem* item = FindChild(parent, row.id);
    if (item == nullptr) {
      item = dbusmenu_menuitem_new_with_id(row.id);
      SetProperties(item, row);
      g_signal_connect(item, DBUSMENU_MENUITEM_SIGNAL_ITEM_ACTIVATED,
                       G_CALLBACK(Activated), this);
      Merge(item, row.children);
      dbusmenu_menuitem_child_add_position(parent, item, position);
      g_object_unref(item);
    } else {
      SetProperties(item, row);
      Merge(item, row.children);
      dbusmenu_menuitem_child_reorder(parent, item, position);
    }
    position++;
  }
}

void TrayMenu::SetProperties(DbusmenuMenuitem* item, const TrayMenuRow& row) {
  // Setting a property to the value it has sends nothing.
  if (row.type == "separator") {
    dbusmenu_menuitem_property_set(item, DBUSMENU_MENUITEM_PROP_TYPE,
                                   DBUSMENU_CLIENT_TYPES_SEPARATOR);
    return;
  }
  dbusmenu_menuitem_property_set(item, DBUSMENU_MENUITEM_PROP_LABEL,
                                 row.label.c_str());
  dbusmenu_menuitem_property_set_bool(item, DBUSMENU_MENUITEM_PROP_ENABLED,
                                      !row.disabled);
  if (row.type == "checkbox") {
    dbusmenu_menuitem_property_set(item, DBUSMENU_MENUITEM_PROP_TOGGLE_TYPE,
                                   DBUSMENU_MENUITEM_TOGGLE_CHECK);
    dbusmenu_menuitem_property_set_int(
        item, DBUSMENU_MENUITEM_PROP_TOGGLE_STATE,
        row.checked ? DBUSMENU_MENUITEM_TOGGLE_STATE_CHECKED
                    : DBUSMENU_MENUITEM_TOGGLE_STATE_UNCHECKED);
  } else if (row.type == "submenu") {
    dbusmenu_menuitem_property_set(item, DBUSMENU_MENUITEM_PROP_CHILD_DISPLAY,
                                   DBUSMENU_MENUITEM_CHILD_DISPLAY_SUBMENU);
  }
}

void TrayMenu::Activated(DbusmenuMenuitem* item, guint, gpointer data) {
  static_cast<TrayMenu*>(data)->select_(dbusmenu_menuitem_get_id(item));
}
