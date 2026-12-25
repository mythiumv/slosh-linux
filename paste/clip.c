// The clipboard, for Slosh's history and for pasting.
//   slosh-clip watch <folder> <pictures 0|1>  prints a line of JSON for everything copied and keeps it in the folder
//   slosh-clip set text|image|files <file>    puts it on the clipboard
//   slosh-clip say <words>                    puts words on it
//   slosh-clip lend <words>                   does so until they are pasted, then puts back what was there
// Say comes back once it is there; a copy of it stays to hand it out, as Wayland wants. The other
// two do so too, but first say "ready", "read" each time an app takes it, and "unread" when none did:
// then what was lent stays on the clipboard.
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>

#define MARK "application/x-slosh-lent"                 // Not for the history
#define BACK "application/x-slosh-back"                 // Nor is what was put back
#define KEPT "application/x-slosh-kept"                 // From the history, so it is known
#define HINT "x-kde-passwordManagerHint"
#define GNOME "x-special/gnome-copied-files"
#define TEXTMAX (8u << 20)
#define PICTUREMAX (64u << 20)
#define MIMES 48

// ext_data_control_v1
static const struct wl_interface manager_i, device_i, source_i, offer_i;
static const struct wl_interface *none[4], *t_source[] = {&source_i}, *t_device[] = {&device_i, &wl_seat_interface}, *t_offer[] = {&offer_i};
static const struct wl_message manager_r[] = {{"create_data_source","n",t_source},{"get_data_device","no",t_device},{"destroy","",none}};
static const struct wl_message device_r[] = {{"set_selection","?o",t_source},{"destroy","",none},{"set_primary_selection","?o",t_source}};
static const struct wl_message device_e[] = {{"data_offer","n",t_offer},{"selection","?o",t_offer},{"finished","",none},{"primary_selection","?o",t_offer}};
static const struct wl_message source_r[] = {{"offer","s",none},{"destroy","",none}};
static const struct wl_message source_e[] = {{"send","sh",none},{"cancelled","",none}};
static const struct wl_message offer_r[] = {{"receive","sh",none},{"destroy","",none}};
static const struct wl_message offer_e[] = {{"offer","s",none}};
static const struct wl_interface manager_i = {"ext_data_control_manager_v1", 1, 3, manager_r, 0, NULL};
static const struct wl_interface device_i = {"ext_data_control_device_v1", 1, 3, device_r, 4, device_e};
static const struct wl_interface source_i = {"ext_data_control_source_v1", 1, 2, source_r, 2, source_e};
static const struct wl_interface offer_i = {"ext_data_control_offer_v1", 1, 2, offer_r, 1, offer_e};
#define CALL(p, op, ...) wl_proxy_marshal_flags((struct wl_proxy *)(p), op, NULL, 1, 0, __VA_ARGS__)
#define DROP(p) wl_proxy_marshal_flags((struct wl_proxy *)(p), 1, NULL, 1, WL_MARSHAL_FLAG_DESTROY)

struct offer { struct wl_proxy *p; char *mime[MIMES]; int n; };
struct item { const char *mime; char *data; size_t len; };

static struct wl_display *screen;
static struct wl_proxy *manager, *device;
static struct wl_seat *seat;
static struct offer *now;                               // What is on the clipboard
static int changed, gone, reads;
static struct item items[MIMES + 8];
static int count;

static long ms(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000 + t.tv_nsec / 1000000; }

static void drop(struct offer *o) {
    if (!o) return;
    for (int i = 0; i < o->n; i++) free(o->mime[i]);
    DROP(o->p);
    free(o);
}
static void on_mime(void *d, struct wl_proxy *p, const char *m) { struct offer *o = d; if (o->n < MIMES) o->mime[o->n++] = strdup(m); }
static void (*const offer_l[])(void) = {(void (*)(void))on_mime};
static void on_offer(void *d, struct wl_proxy *dev, struct wl_proxy *p) {
    struct offer *o = calloc(1, sizeof *o);
    o->p = p;
    wl_proxy_add_listener(p, (void (**)(void))offer_l, o);
}
static void on_selection(void *d, struct wl_proxy *dev, struct wl_proxy *p) {
    struct offer *o = p ? wl_proxy_get_user_data(p) : NULL;
    if (now && now != o) drop(now);
    now = o;
    changed = 1;
}
static void on_finished(void *d, struct wl_proxy *dev) { exit(1); }
static void on_primary(void *d, struct wl_proxy *dev, struct wl_proxy *p) {
    static struct offer *last;                          // Selected with the mouse, which is not copying
    struct offer *o = p ? wl_proxy_get_user_data(p) : NULL;
    if (last && last != o) drop(last);
    last = o;
}
static void (*const device_l[])(void) = {(void (*)(void))on_offer, (void (*)(void))on_selection, (void (*)(void))on_finished, (void (*)(void))on_primary};

static void add(void *d, struct wl_registry *r, uint32_t n, const char *i, uint32_t v) {
    if (!strcmp(i, manager_i.name)) manager = wl_registry_bind(r, n, &manager_i, 1);
    else if (!strcmp(i, "wl_seat") && !seat) seat = wl_registry_bind(r, n, &wl_seat_interface, 1);
}
static void del(void *d, struct wl_registry *r, uint32_t n) {}
static const struct wl_registry_listener registry_l = {add, del};
static int start(void) {
    if (!(screen = wl_display_connect(NULL))) return 0;
    wl_registry_add_listener(wl_display_get_registry(screen), &registry_l, NULL);
    wl_display_roundtrip(screen);
    if (!manager || !seat) return 0;
    device = wl_proxy_marshal_flags(manager, 1, &device_i, 1, 0, NULL, seat);
    wl_proxy_add_listener(device, (void (**)(void))device_l, NULL);
    wl_display_roundtrip(screen);
    return 1;
}

static int has(struct offer *o, const char *m) { for (int i = 0; o && i < o->n; i++) if (!strcasecmp(o->mime[i], m)) return i + 1; return 0; }

// Reads one kind of what is on the clipboard; NULL when it is too much or takes too long
static char *take(struct offer *o, const char *mime, size_t most, size_t *len) {
    int p[2];
    *len = 0;
    if (pipe2(p, O_CLOEXEC)) return NULL;
    CALL(o->p, 0, mime, p[1]);
    wl_display_flush(screen);
    close(p[1]);
    fcntl(p[0], F_SETFL, O_NONBLOCK);
    size_t room = 1 << 16;
    char *b = malloc(room + 1);
    for (;;) {
        struct pollfd f = {p[0], POLLIN, 0};
        if (poll(&f, 1, 3000) <= 0) { free(b); b = NULL; break; }
        if (*len == room) { room *= 2; if (room > most * 2) { free(b); b = NULL; break; } b = realloc(b, room + 1); }
        ssize_t n = read(p[0], b + *len, room - *len);
        if (n < 0 && (errno == EAGAIN || errno == EINTR)) continue;
        if (n <= 0) break;
        *len += n;
    }
    close(p[0]);
    if (b && *len > most) { free(b); b = NULL; }
    if (b) b[*len] = 0;
    return b;
}

// Handing out

static int told = -1;                                   // Where the one that was started listens
static void report(const char *what) { if (told >= 0 && write(told, what, strlen(what)) < 0) told = -1; }
static void enough(void) { if (told >= 0) close(told); told = -1; }

static void on_send(void *d, struct wl_proxy *s, const char *mime, int fd) {
    fcntl(fd, F_SETFL, O_NONBLOCK);
    for (int i = 0; i < count; i++) if (!strcmp(items[i].mime, mime)) {
        size_t at = 0;
        while (at < items[i].len) {
            ssize_t n = write(fd, items[i].data + at, items[i].len - at);
            if (n > 0) { at += n; continue; }
            struct pollfd f = {fd, POLLOUT, 0};
            if ((n < 0 && errno != EAGAIN && errno != EINTR) || poll(&f, 1, 3000) <= 0) break;
        }
        break;
    }
    close(fd);
    reads++;
    report("read\n");
}
static void on_cancelled(void *d, struct wl_proxy *s) { if (d == (void *)(long)gone) exit(0); }
static void (*const source_l[])(void) = {(void (*)(void))on_send, (void (*)(void))on_cancelled};
static struct wl_proxy *give(int turn) {
    struct wl_proxy *s = wl_proxy_marshal_flags(manager, 0, &source_i, 1, 0, NULL);
    wl_proxy_add_listener(s, (void (**)(void))source_l, (void *)(long)turn);
    for (int i = 0; i < count; i++) CALL(s, 0, items[i].mime);
    CALL(device, 0, s);
    wl_display_roundtrip(screen);
    return s;
}
static void put(const char *mime, char *data, size_t len) { if (count < MIMES + 8) items[count++] = (struct item){mime, data, len}; }
static void put_text(char *t, size_t n) {
    static const char *kinds[] = {"text/plain;charset=utf-8", "text/plain", "UTF8_STRING", "STRING", "TEXT"};
    for (int i = 0; i < 5; i++) put(kinds[i], t, n);
}
static void stay(int talk) {
    int p[2];
    if (talk && pipe2(p, O_CLOEXEC)) talk = 0;
    if (fork()) {
        char b[256];
        ssize_t n;
        if (talk) { close(p[1]); while ((n = read(p[0], b, sizeof b)) > 0) if (write(1, b, n) < 0) break; }
        _exit(0);
    }
    if (talk) { close(p[0]); told = p[1]; report("ready\n"); }
    setsid();
    int n = open("/dev/null", O_RDWR);
    dup2(n, 0); dup2(n, 1); dup2(n, 2);
}
// file:///a%20b lines to plain paths
static char *paths(const char *t, size_t n, size_t *len) {
    char *o = malloc(n + 1);
    size_t k = 0;
    for (size_t i = 0; i < n;) {
        if ((!i || t[i - 1] == '\n') && !strncmp(t + i, "file://", 7)) { i += 7; continue; }
        unsigned x;
        if (t[i] == '%' && i + 2 < n && sscanf(t + i + 1, "%2x", &x) == 1) { o[k++] = x; i += 3; continue; }
        if (t[i] != '\r') o[k++] = t[i];
        i++;
    }
    while (k && o[k - 1] == '\n') k--;
    o[k] = 0;
    *len = k;
    return o;
}

// Watching

static void quote(const char *t, size_t n) {
    if (n > 2000) { n = 2000; while (n && (t[n] & 0xc0) == 0x80) n--; }
    putchar('"');
    for (size_t i = 0; i < n;) {
        unsigned char c = t[i];
        int more = c < 0x80 ? 0 : c >= 0xc2 && c < 0xe0 ? 1 : c >= 0xe0 && c < 0xf0 ? 2 : c >= 0xf0 && c < 0xf5 ? 3 : -1;
        for (int k = 1; k <= more; k++) if (i + k >= n || (t[i + k] & 0xc0) != 0x80) { more = -1; break; }
        if (more < 0) { putchar('?'); i++; continue; }
        if (c == '"' || c == '\\') { putchar('\\'); putchar(c); }
        else if (c < 0x20 || c == 0x7f) printf("\\u%04x", c);
        else fwrite(t + i, 1, more + 1, stdout);
        i += more + 1;
    }
    putchar('"');
}
static void look(const char *folder, int pictures) {
    size_t n;
    char *t = NULL, *h;
    const char *kind = NULL;
    if (!now || !now->n) { puts("{\"kind\":\"empty\"}"); return; }
    if (has(now, MARK) || has(now, BACK)) { puts("{\"kind\":\"own\"}"); return; }
    // Not read, or it would look as if an app had taken it
    if (has(now, KEPT)) { puts("{\"kind\":\"kept\"}"); return; }
    if (has(now, HINT)) {
        h = take(now, now->mime[has(now, HINT) - 1], 4096, &n);
        int secret = !h || strncmp(h, "public", 6);     // When in doubt it is a secret
        free(h);
        if (secret) { puts("{\"kind\":\"secret\"}"); return; }
    }
    static const char *texts[] = {"text/plain;charset=utf-8", "UTF8_STRING", "text/plain"};
    if (has(now, "text/uri-list")) {
        t = take(now, "text/uri-list", TEXTMAX, &n);
        // Links from a browser are text
        if (t && !strncmp(t, "file://", 7)) kind = "files"; else { free(t); t = NULL; }
    }
    for (int i = 0; !t && i < 3; i++) if (has(now, texts[i])) { t = take(now, texts[i], TEXTMAX, &n); kind = "text"; }
    if (kind && !strcmp(kind, "text") && t && !t[strspn(t, " \t\r\n")]) { free(t); t = NULL; }
    if (!t && has(now, "image/png")) {
        if (!pictures) { puts("{\"kind\":\"skipped\"}"); return; }
        t = take(now, "image/png", PICTUREMAX, &n);
        kind = "image";
        if (t && (n < 33 || memcmp(t, "\x89PNG", 4))) { free(t); t = NULL; }
    }
    if (!t) { puts("{\"kind\":\"skipped\"}"); return; }
    unsigned long long id = 14695981039346656037ull;
    for (size_t i = 0; i < n; i++) id = (id ^ (unsigned char)t[i]) * 1099511628211ull;
    char path[4096], part[4200];
    snprintf(path, sizeof path, "%s/%016llx", folder, id);
    snprintf(part, sizeof part, "%s.part", path);
    if (access(path, F_OK)) {
        FILE *f = fopen(part, "w");
        int good = f && fwrite(t, 1, n, f) == n;
        if (f && fclose(f)) good = 0;
        if (!good || rename(part, path)) { unlink(part); free(t); puts("{\"kind\":\"skipped\"}"); return; }
    }
    printf("{\"kind\":\"%s\",\"id\":\"%016llx\",\"size\":%zu", kind, id, n);
    if (!strcmp(kind, "image")) {
        unsigned char *u = (unsigned char *)t;
        printf(",\"w\":%u,\"h\":%u", u[16] << 24 | u[17] << 16 | u[18] << 8 | u[19], u[20] << 24 | u[21] << 16 | u[22] << 8 | u[23]);
    } else {
        size_t k = n;
        char *p = !strcmp(kind, "files") ? paths(t, n, &k) : t;
        printf(",\"text\":");
        quote(p, k);
        if (p != t) free(p);
    }
    puts("}");
    free(t);
}

// Lets Wayland say something, for at most so many ms
static void turn(long left) {
    while (wl_display_prepare_read(screen)) wl_display_dispatch_pending(screen);
    wl_display_flush(screen);
    struct pollfd f = {wl_display_get_fd(screen), POLLIN, 0};
    if (poll(&f, 1, left) > 0) wl_display_read_events(screen); else wl_display_cancel_read(screen);
    if (wl_display_dispatch_pending(screen) < 0) exit(1);
}

int main(int argc, char **argv) {
    const char *what = argc > 1 ? argv[1] : "";
    signal(SIGPIPE, SIG_IGN);
    umask(077);
    if (!strcmp(what, "watch") && argc == 4) {
        prctl(PR_SET_PDEATHSIG, SIGTERM);               // Leaves with Slosh
        if (!start()) return 2;
        setvbuf(stdout, NULL, _IOLBF, 0);
        do {
            if (!changed) continue;
            changed = 0;
            look(argv[2], argv[3][0] == '1');
            fflush(stdout);
        } while (wl_display_dispatch(screen) >= 0);
        return 1;
    }
    if (!strcmp(what, "set") && argc == 4) {
        size_t n = 0, k;
        FILE *f = fopen(argv[3], "r");
        struct stat s;
        if (!f || fstat(fileno(f), &s)) return 1;
        char *t = malloc(s.st_size + 1);
        n = fread(t, 1, s.st_size, f);
        fclose(f);
        if (!strcmp(argv[2], "image")) put("image/png", t, n);
        else if (!strcmp(argv[2], "files")) {
            put("text/uri-list", t, n);
            char *g = malloc(n + 6);
            memcpy(g, "copy\n", 5); k = 5;
            for (size_t i = 0; i < n; i++) if (t[i] != '\r') g[k++] = t[i];
            while (k && g[k - 1] == '\n') k--;
            put(GNOME, g, k);
            char *p = paths(t, n, &k);
            put_text(p, k);
        } else put_text(t, n);
        put(KEPT, "", 0);
    } else if ((!strcmp(what, "say") || !strcmp(what, "lend")) && argc == 3) put_text(argv[2], strlen(argv[2]));
    else { fprintf(stderr, "slosh-clip watch|set|say|lend\n"); return 1; }
    if (!start()) return 2;
    if (strcmp(what, "lend")) {
        gone = 1;
        give(1);
        stay(!strcmp(what, "set"));
        for (long end = ms() + 3000; told >= 0;) {
            long left = end - ms();
            if (left <= 0) { if (!reads) report("unread\n"); enough(); break; }
            turn(left);
        }
        while (wl_display_dispatch(screen) >= 0) {}
        return 0;
    }
    // An earlier one is still lent: what was there before it comes back first
    for (long end = ms() + 4000, left; has(now, MARK) && (left = end - ms()) > 0;) turn(left);
    // Everything the old owner offers, except the same picture in many formats
    struct item old[MIMES + 8];
    int olds = 0;
    size_t all = 0;
    for (int i = 0; now && i < now->n; i++) {
        if (!strncmp(now->mime[i], "image/", 6) && strcmp(now->mime[i], "image/png") && has(now, "image/png")) continue;
        if (!strcmp(now->mime[i], MARK) || !strcmp(now->mime[i], BACK) || all > PICTUREMAX) continue;
        size_t n;
        char *t = take(now, now->mime[i], PICTUREMAX, &n);
        if (t) { old[olds++] = (struct item){strdup(now->mime[i]), t, n}; all += n; }
    }
    put(MARK, "", 0);
    gone = 1;
    struct wl_proxy *lent = give(1);
    stay(1);
    // Until it was read and nobody asks any more
    long from = ms(), last = 0;
    int seen = 0;
    for (;;) {
        if (reads != seen) { seen = reads; last = ms(); }
        long left = seen ? last + 800 - ms() : from + 3000 - ms();
        if (left <= 0) break;
        turn(left);
    }
    if (!seen) {                                        // Nobody took it, so it is yours to paste
        gone = 2;
        count--;                                        // Without the mark
        give(2);
        report("unread\n"); enough();
        while (wl_display_dispatch(screen) >= 0) {}
        return 0;
    }
    enough();
    gone = 2;                                           // Losing it to ourselves is fine
    if (!olds) { DROP(lent); wl_display_roundtrip(screen); return 0; }
    memcpy(items, old, sizeof old);
    count = olds;
    put(BACK, "", 0);
    give(2);
    while (wl_display_dispatch(screen) >= 0) {}
    return 0;
}
