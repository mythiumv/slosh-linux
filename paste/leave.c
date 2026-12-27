// slosh-leave [Plasma's own]: answers when something asks for Plasma's logout screen, such as
// Ctrl+Alt+Del. Opens Slosh's, or Plasma's own when Slosh does not answer.
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <systemd/sd-bus.h>
#define NAME "org.kde.LogoutPrompt"
static const char *asked;
static int any(sd_bus_message *m, void *d, sd_bus_error *e) {
    static const char *known[] = {"promptAll", "promptLogout", "promptReboot", "promptShutDown"};
    for (int i = 0; i < 4; i++) if (sd_bus_message_is_method_call(m, NAME, known[i])) { asked = known[i]; return sd_bus_reply_method_return(m, ""); }
    return 0;
}
int main(int c, char **v) {
    sd_bus *b;
    if (sd_bus_open_user(&b) < 0 || sd_bus_add_object(b, NULL, "/LogoutPrompt", any, NULL) < 0 || sd_bus_request_name(b, NAME, 0) < 0) return 1;
    while (!asked) {
        int r = sd_bus_process(b, NULL);
        if (r < 0) return 1;
        if (!r && !asked && sd_bus_wait(b, 10000000) <= 0) return 0;    // Nobody asked after all
    }
    sd_bus_flush(b);
    // qs says all went well even when Slosh does not know the command
    if (!system("timeout 3 qs -c slosh ipc call slosh power 2>/dev/null | grep -qx 'power\\|closed'")) return 0;
    sd_bus_flush_close_unref(b);
    // Turns into Plasma's, as whatever the bus started ends together with it. The other half asks it.
    if (fork()) { execl(c > 1 ? v[1] : "/usr/lib/ksmserver-logout-greeter", "ksmserver-logout-greeter", NULL); return 1; }
    if (sd_bus_open_user(&b) < 0) return 1;
    for (int i = 0; i < 100; i++, usleep(50000))
        if (sd_bus_get_name_creds(b, NAME, 0, NULL) >= 0) return sd_bus_call_method(b, NAME, "/LogoutPrompt", NAME, asked, NULL, NULL, "") < 0;
    return 1;
}
