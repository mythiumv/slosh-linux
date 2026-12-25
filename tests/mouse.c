// A virtual mouse for KWin, used by mouse.py. Reads "m x y" (move), "d b"/"u b" (button), "k code" (key), "h code"/"r code" (hold/release key), "s n" (scroll), "w ms" (wait), "e 0" (answer) from stdin
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <wayland-client.h>
#include <linux/input-event-codes.h>
static const struct wl_interface *none[8];
static const struct wl_message req[] = {{"authenticate","ss",none},{"pointer_motion","ff",none},{"button","uu",none},{"axis","uf",none},
 {"touch_down","2uff",none},{"touch_motion","2uff",none},{"touch_up","2u",none},{"touch_cancel","2",none},{"touch_frame","2",none},{"pointer_motion_absolute","3ff",none},{"keyboard_key","4uu",none}};
static const struct wl_interface fake = {"org_kde_kwin_fake_input", 4, 11, req, 0, NULL};
static struct wl_proxy *f;
static void add(void *d, struct wl_registry *r, uint32_t n, const char *i, uint32_t v){ if(!strcmp(i,fake.name)) f = wl_registry_bind(r,n,&fake,4); }
static void del(void *d, struct wl_registry *r, uint32_t n){}
static const struct wl_registry_listener l = {add, del};
#define SEND(op, ...) wl_proxy_marshal_flags(f, op, NULL, 4, 0, __VA_ARGS__)
int main(void){
 struct wl_display *d = wl_display_connect(NULL); if(!d) return 1;
 wl_registry_add_listener(wl_display_get_registry(d), &l, NULL); wl_display_roundtrip(d);
 if(!f){ fprintf(stderr,"no fake input\n"); return 1; }
 SEND(0, "slosh test", "test"); wl_display_roundtrip(d);
 char c; double a, b;
 while(scanf(" %c %lf", &c, &a) == 2){
  if(c=='m'){ scanf("%lf",&b); SEND(9, wl_fixed_from_double(a), wl_fixed_from_double(b)); }
  else if(c=='d'||c=='u') SEND(2, (uint32_t)a, (uint32_t)(c=='d'));
  else if(c=='k'){ SEND(10, (uint32_t)a, 1u); wl_display_roundtrip(d); usleep(20000); SEND(10, (uint32_t)a, 0u); }
  else if(c=='h'||c=='r') SEND(10, (uint32_t)a, (uint32_t)(c=='h'));
  else if(c=='s') SEND(3, 0u, wl_fixed_from_double(a));
  else if(c=='e'){ puts("done"); fflush(stdout); }
  else if(c=='w') usleep(a*1000);
  wl_display_roundtrip(d);
 }
 return 0; }
