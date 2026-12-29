#include "egl_vendor.h"
#include "my_application.h"

int main(int argc, char** argv) {
  skip_unused_nvidia_egl();
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
