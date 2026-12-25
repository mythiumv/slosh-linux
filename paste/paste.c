// slosh-paste [shift]: presses Ctrl+V, or Ctrl+Shift+V, in the focused window. That is
// all it can do. KWin 6.8 lets any program that is not in a sandbox do so; older ones
// look for it in slosh-paste.desktop.
// Ends with 2 when KWin does not let it.
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <wayland-client.h>
#include <linux/input-event-codes.h>
static const struct wl_interface *none[8];
static const struct wl_message req[] = {{"authenticate","ss",none},{"pointer_motion","ff",none},{"button","uu",none},{"axis","uf",none},
 {"touch_down","2uff",none},{"touch_motion","2uff",none},{"touch_up","2u",none},{"touch_cancel","2",none},{"touch_frame","2",none},
 {"pointer_motion_absolute","3ff",none},{"keyboard_key","4uu",none},{"destroy","5",none},{"keyboard_keysym","6uu",none}};
static const struct wl_interface fake = {"org_kde_kwin_fake_input", 6, 13, req, 0, NULL};
static struct wl_proxy *f;
static uint32_t version;
static void add(void *d, struct wl_registry *r, uint32_t n, const char *i, uint32_t v) {
    if (!strcmp(i, fake.name)) { version = v < 6 ? v : 6; f = wl_registry_bind(r, n, &fake, version); }
}
static void del(void *d, struct wl_registry *r, uint32_t n) {}
static const struct wl_registry_listener l = {add, del};
#define SEND(op, ...) wl_proxy_marshal_flags(f, op, NULL, version, 0, __VA_ARGS__)
int main(int argc, char **argv) {
    int shift = argc > 1 && !strcmp(argv[1], "shift");
    struct wl_display *w = wl_display_connect(NULL);
    if (!w) return 2;
    wl_registry_add_listener(wl_display_get_registry(w), &l, NULL);
    wl_display_roundtrip(w);
    if (!f || version < 4) return 2;
    SEND(0, "Slosh", "Pastes what you picked");
    // By its letter where KWin can, so it is right on every keyboard layout
#define V(down) (version >= 6 ? (void)SEND(12, (uint32_t)'v', down) : (void)SEND(10, KEY_V, down))
    SEND(10, KEY_LEFTCTRL, 1);
    if (shift) SEND(10, KEY_LEFTSHIFT, 1);
    V(1);
    wl_display_roundtrip(w); usleep(15000);
    V(0);
    if (shift) SEND(10, KEY_LEFTSHIFT, 0);
    SEND(10, KEY_LEFTCTRL, 0);
    wl_display_roundtrip(w);
    wl_display_disconnect(w);
    return 0;
}
