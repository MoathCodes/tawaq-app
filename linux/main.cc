#include <malloc.h>

#include "egl_vendor.h"
#include "my_application.h"

int main(int argc, char** argv) {
  // Every thread that asks for memory gets a pool of its own, and what is free
  // in one is no use to the others. The app has some forty mostly idle threads.
  mallopt(M_ARENA_MAX, 2);
  skip_unused_nvidia_egl();
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
