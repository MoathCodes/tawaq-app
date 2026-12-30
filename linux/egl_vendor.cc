#include "egl_vendor.h"

#include <dlfcn.h>
#include <glib.h>

#include <cstring>

// The list of drivers EGL reads instead of looking for them itself.
static constexpr char kVendorFiles[] = "__EGL_VENDOR_LIBRARY_FILENAMES";
static constexpr char kVendorDirs[] = "__EGL_VENDOR_LIBRARY_DIRS";

// Where EGL looks for drivers, in its own order.
static constexpr const char* kDirectories[] = {
    "/etc/glvnd/egl_vendor.d", "/usr/share/glvnd/egl_vendor.d"};

static guint64 read_pci_number(const gchar* device, const gchar* name) {
  g_autofree gchar* path =
      g_build_filename("/sys/bus/pci/devices", device, name, nullptr);
  g_autofree gchar* text = nullptr;
  if (!g_file_get_contents(path, &text, nullptr, nullptr)) return 0;
  return g_ascii_strtoull(text, nullptr, 16);
}

// True only when the computer lists its graphics cards and nothing in it is
// from NVIDIA. A card that is asleep or has no driver loaded is still listed.
static bool has_no_nvidia_card() {
  constexpr guint64 kNvidia = 0x10de;
  constexpr guint64 kDisplayClass = 0x03;
  g_autoptr(GDir) devices = g_dir_open("/sys/bus/pci/devices", 0, nullptr);
  if (devices == nullptr) return false;
  bool has_display = false;
  while (const gchar* device = g_dir_read_name(devices)) {
    if (read_pci_number(device, "vendor") == kNvidia) return false;
    if (read_pci_number(device, "class") >> 16 == kDisplayClass) {
      has_display = true;
    }
  }
  return has_display;
}

// The installed drivers without NVIDIA's, or null when there is nothing to skip
// or nothing would be left.
static gchar* other_vendor_files() {
  g_autoptr(GPtrArray) others = g_ptr_array_new_with_free_func(g_free);
  bool skipped = false;
  for (const gchar* path : kDirectories) {
    g_autoptr(GDir) directory = g_dir_open(path, 0, nullptr);
    if (directory == nullptr) continue;
    GList* names = nullptr;
    while (const gchar* name = g_dir_read_name(directory)) {
      if (!g_str_has_suffix(name, ".json")) continue;
      names = g_list_insert_sorted(names, g_strdup(name),
                                   reinterpret_cast<GCompareFunc>(g_strcmp0));
    }
    for (GList* name = names; name != nullptr; name = name->next) {
      g_autofree gchar* file = g_build_filename(
          path, static_cast<const gchar*>(name->data), nullptr);
      g_autofree gchar* text = nullptr;
      if (g_file_get_contents(file, &text, nullptr, nullptr) &&
          strstr(text, "libEGL_nvidia") != nullptr) {
        skipped = true;
      } else {
        g_ptr_array_add(others, g_steal_pointer(&file));
      }
    }
    g_list_free_full(names, g_free);
  }
  if (!skipped || others->len == 0) return nullptr;
  g_ptr_array_add(others, nullptr);
  return g_strjoinv(":", reinterpret_cast<gchar**>(others->pdata));
}

void skip_unused_nvidia_egl() {
  // Someone who chose the drivers keeps their choice.
  if (g_getenv(kVendorFiles) != nullptr || g_getenv(kVendorDirs) != nullptr) {
    return;
  }
  if (!has_no_nvidia_card()) return;
  g_autofree gchar* files = other_vendor_files();
  if (files == nullptr) return;

  // EGL reads the list once, on the first question it is asked. Ask one now and
  // take the list away again, so that a browser opened from the app does not
  // inherit it. The library stays loaded: Flutter uses the same one.
  void* egl = dlopen("libEGL.so.1", RTLD_LAZY | RTLD_LOCAL);
  if (egl == nullptr) return;
  using QueryString = const char* (*)(void*, int);
  auto query = reinterpret_cast<QueryString>(dlsym(egl, "eglQueryString"));
  if (query == nullptr) return;
  constexpr int kExtensions = 0x3055;
  g_setenv(kVendorFiles, files, TRUE);
  query(nullptr, kExtensions);
  g_unsetenv(kVendorFiles);
}
