#ifndef DESKTOP_TRAY_TRAY_MENU_H_
#define DESKTOP_TRAY_TRAY_MENU_H_

#include <libdbusmenu-glib/server.h>

#include <functional>
#include <string>
#include <vector>

// One row of the menu. `id` is above zero and stays the same for as long as the
// row means the same thing.
struct TrayMenuRow {
  int id = 0;
  std::string type = "normal";
  std::string label;
  bool disabled = false;
  bool checked = false;
  std::vector<TrayMenuRow> children;
};

// Owns the dbusmenu export at /StatusNotifierItem/Menu.
//
// Panels keep an open menu, and the submenu shown in it, only while the ids in
// it survive. So a new version of the menu is merged into the exported one: a
// row that is still there keeps its id, and only what changed is sent.
class TrayMenu {
 public:
  explicit TrayMenu(std::function<void(int)> select);
  ~TrayMenu();
  TrayMenu(const TrayMenu&) = delete;
  TrayMenu& operator=(const TrayMenu&) = delete;

  void Update(const std::vector<TrayMenuRow>& rows, bool rtl);

 private:
  void Merge(DbusmenuMenuitem* parent, const std::vector<TrayMenuRow>& rows);
  void SetProperties(DbusmenuMenuitem* item, const TrayMenuRow& row);
  static void Activated(DbusmenuMenuitem* item, guint timestamp, gpointer data);

  std::function<void(int)> select_;
  DbusmenuServer* server_;
  DbusmenuMenuitem* root_;
};

#endif
