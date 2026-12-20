#include <sys/prctl.h>

#include "my_application.h"

int main(int argc, char** argv) {
  // The binary is installed with file capabilities (CAP_NET_ADMIN, needed to
  // open the TUN device). The kernel marks such a process as non-dumpable,
  // which makes xdg-desktop-portal reject every portal request with
  // "Portal operation not allowed: Unable to open /proc/<pid>/root" and
  // breaks the XDG file dialogs (import/export/save). Restore the default
  // dumpable state of a regular user application so desktop portals,
  // accessibility and crash reporting behave normally. This does not affect
  // the capabilities of the process.
  prctl(PR_SET_DUMPABLE, 1, 0, 0, 0);
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
