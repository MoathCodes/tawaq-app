#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  FlMethodChannel* single_instance_channel;
  FlEngine* engine;
  gboolean pending_activation;
  gboolean bootstrap_complete;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

static constexpr char kSingleInstanceChannel[] = "tawaq/single_instance";
static void activate_main_window(MyApplication* self) {
  if (!self->bootstrap_complete) self->pending_activation = TRUE;
  GList* windows = gtk_application_get_windows(GTK_APPLICATION(self));
  if (windows == nullptr) return;
  GtkWindow* window = GTK_WINDOW(windows->data);
  gtk_widget_show(GTK_WIDGET(window));
  gtk_window_deiconify(window);
  gtk_window_present(window);
}

static void single_instance_method_call_cb(FlMethodChannel* channel,
                                           FlMethodCall* method_call,
                                           gpointer user_data) {
  (void)channel;
  MyApplication* self = MY_APPLICATION(user_data);
  const gchar* method = fl_method_call_get_name(method_call);
  g_autoptr(FlMethodResponse) response = nullptr;

  if (g_strcmp0(method, "activate") == 0) {
    activate_main_window(self);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "completeBootstrap") == 0) {
    FlValue* args = fl_method_call_get_args(method_call);
    FlValue* hidden = args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP
                          ? fl_value_lookup_string(args, "launchHidden")
                          : nullptr;
    if (hidden == nullptr || fl_value_get_type(hidden) != FL_VALUE_TYPE_BOOL) {
      response = FL_METHOD_RESPONSE(fl_method_error_response_new(
          "INVALID_ARGUMENT", "launchHidden must be a bool", nullptr));
    } else {
      if (!self->bootstrap_complete) {
        self->bootstrap_complete = TRUE;
        if (fl_value_get_bool(hidden) && !self->pending_activation) {
          GList* windows = gtk_application_get_windows(GTK_APPLICATION(self));
          if (windows != nullptr) gtk_widget_hide(GTK_WIDGET(windows->data));
        } else {
          activate_main_window(self);
        }
        self->pending_activation = FALSE;
      }
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    }
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  fl_method_call_respond(method_call, response, nullptr);
}

// Flutter looks for the window's Wayland surface when the widget it draws in is
// mapped, but GTK makes that surface only after the widgets, so a window shown
// again after it was hidden stays blank until it is resized. Mapping the widget
// once more, now that the surface is there, lets Flutter find it.
static void window_mapped_cb(GtkWidget*, GtkWidget* view) {
  GtkWidget* widget = view;
  while (GTK_IS_CONTAINER(widget)) {
    g_autoptr(GList) children =
        gtk_container_get_children(GTK_CONTAINER(widget));
    if (children == nullptr) return;
    widget = GTK_WIDGET(children->data);
  }
  gtk_widget_set_child_visible(widget, FALSE);
  gtk_widget_set_child_visible(widget, TRUE);
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  GtkApplication* gtk_application = GTK_APPLICATION(application);
  GList* windows = gtk_application_get_windows(gtk_application);

  // A release/profile launch with the same application ID is forwarded here
  // by GApplication. Reuse the existing Flutter window instead of creating a
  // second engine. GtkApplication also forwards launcher activation metadata,
  // allowing the compositor to treat this as a user-requested focus change.
  if (windows != nullptr) {
    activate_main_window(self);
    return;
  }

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(gtk_application));

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users will be using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).
  gboolean use_header_bar = TRUE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
      use_header_bar = FALSE;
    }
  }
#endif
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    // The app hides this bar and draws its own. Hiding it after the first
    // frame can leave the content one bar too low, so it starts hidden.
    gtk_header_bar_set_title(header_bar, "Tawaq");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "Tawaq");
  }

  gtk_window_set_default_size(window, 1280, 720);
  gtk_widget_show(GTK_WIDGET(window));

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(project, self->dart_entrypoint_arguments);

  // Draw with Skia, as every release so far has. The newer Impeller takes five
  // times as long for a Quran page here, and keeps twice the graphics memory.
  fl_dart_project_set_enable_impeller(project, FALSE);

  FlView* view = fl_view_new(project);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));
  // After the plugins: window_manager removes the first handler that has the
  // view as its data, which must be the close handler of Flutter.
  g_signal_connect(window, "map", G_CALLBACK(window_mapped_cb), view);

  // Flutter can leave a timer behind that uses the engine after closing the
  // window has freed it, which crashes. Keep the engine until the main loop has
  // ended and no timer can run.
  self->engine = FL_ENGINE(g_object_ref(fl_view_get_engine(view)));

  FlBinaryMessenger* messenger = fl_engine_get_binary_messenger(self->engine);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->single_instance_channel = fl_method_channel_new(
      messenger, kSingleInstanceChannel, FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      self->single_instance_channel, single_instance_method_call_cb, self,
      nullptr);

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application, gchar*** arguments, int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
     g_warning("Failed to register: %s", error->message);
     *exit_status = 1;
     return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  gtk_window_set_default_icon_name("tawaq");

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  //MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_object(&self->single_instance_channel);
  g_clear_object(&self->engine);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line = my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {
  self->single_instance_channel = nullptr;
  self->engine = nullptr;
  self->pending_activation = FALSE;
  self->bootstrap_complete = FALSE;
}

MyApplication* my_application_new() {
  // Flutter debug builds remain non-unique for parallel `flutter run`
  // sessions. Profile and release builds use GtkApplication's native
  // per-session uniqueness before Dart or any app storage is initialized.
#ifdef NDEBUG
  const GApplicationFlags flags = static_cast<GApplicationFlags>(0);
#else
  const GApplicationFlags flags = G_APPLICATION_NON_UNIQUE;
#endif
  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID,
                                     "flags", flags, nullptr));
}
