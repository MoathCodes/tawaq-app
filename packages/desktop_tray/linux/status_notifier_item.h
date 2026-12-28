#ifndef DESKTOP_TRAY_STATUS_NOTIFIER_ITEM_H_
#define DESKTOP_TRAY_STATUS_NOTIFIER_ITEM_H_

#include <gio/gio.h>

#include <functional>
#include <string>

// Owns the StatusNotifierItem export. TrayMenu owns the menu export at
// /StatusNotifierItem/Menu on the same shared session-bus connection.
class StatusNotifierItem {
 public:
  explicit StatusNotifierItem(std::function<void()> activate);
  ~StatusNotifierItem();
  StatusNotifierItem(const StatusNotifierItem&) = delete;
  StatusNotifierItem& operator=(const StatusNotifierItem&) = delete;

  bool Start(const char* icon_path, bool needs_attention, GError** error);
  // `description` may hold the tooltip markup of the StatusNotifierItem
  // specification; `title` is plain text.
  void SetToolTip(const char* title, const char* description);
  // An item that needs attention is one the panel should bring forward.
  bool SetIcon(const char* icon_path, bool needs_attention, GError** error);
  // Whether a panel owns the watcher name. It may still refuse the item.
  static bool IsAvailable();
  // Whether the current panel has accepted this item.
  bool IsRegistered() const { return registered_; }

 private:
  void Emit(const char* signal, GVariant* parameters = nullptr);
  void RegisterWithWatcher();
  const char* Status() const;
  GVariant* Property(const char* name);
  static void MethodCall(GDBusConnection*, const gchar*, const gchar*,
                         const gchar*, const gchar*, GVariant*,
                         GDBusMethodInvocation*, gpointer);
  static GVariant* GetProperty(GDBusConnection*, const gchar*, const gchar*,
                               const gchar*, const gchar*, GError**, gpointer);
  static void WatcherAppeared(GDBusConnection*, const gchar*, const gchar*,
                              gpointer);
  static void WatcherVanished(GDBusConnection*, const gchar*, gpointer);

  std::function<void()> activate_;
  GDBusConnection* connection_ = nullptr;
  GCancellable* cancellable_ = g_cancellable_new();
  bool registered_ = false;
  guint registration_ = 0;
  guint watcher_ = 0;
  std::string icon_name_;
  std::string icon_directory_;
  std::string tooltip_title_;
  std::string tooltip_description_;
  bool needs_attention_ = false;
};

#endif
