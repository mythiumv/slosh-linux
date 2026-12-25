/* What is playing, as a few frequency bands, for the little visualizer.
 *
 *   slosh-bands COUNT [NODE]
 *
 * Listens to what NODE (an output) plays and prints a line for each moment that
 * looks different: one letter per band, '0' for nothing up to 'o' for the most.
 * In silence it prints one line of '0' and then nothing. It never keeps an output
 * awake, records nothing, and PipeWire does not wake it while nothing plays.
 */
#include <math.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <pipewire/pipewire.h>
#include <spa/param/audio/format-utils.h>

#define MOST 32
#define RATE 48000
#define FRAME (RATE / 30)               /* At most 30 lines a second */
#define STEPS 63

struct band { float b0, a1, a2, z1, z2, y1, y2, sum, level; };
static struct band bands[MOST];
static int count, gathered, quiet = 1;
static char last[MOST + 2];
static struct pw_main_loop *loop;
static struct pw_stream *stream;

static void tune(void) {
    /* From 45 Hz to 14 kHz, each as wide as the step to the next */
    double step = pow(14000.0 / 45, 1.0 / (count > 1 ? count - 1 : 1)), q = 1 / (sqrt(step) - 1 / sqrt(step));
    for (int i = 0; i < count; i++) {
        double w = 2 * M_PI * 45 * pow(step, i) / RATE, alpha = sin(w) / (2 * q), a0 = 1 + alpha;
        bands[i] = (struct band){ .b0 = alpha / a0, .a1 = -2 * cos(w) / a0, .a2 = (1 - alpha) / a0 };
    }
}
static void say(void) {
    char line[MOST + 2];
    for (int i = 0; i < count; i++) {
        struct band *b = &bands[i];
        /* 50 dB from the bottom to the top. High notes carry less, so they count for more. */
        float db = 10 * log10f(b->sum / gathered + 1e-10f) + 12.0f * i / count;
        float to = fminf(fmaxf((db + 60) / 50, 0), 1);
        b->level = to > b->level ? b->level + (to - b->level) * 0.7f : fmaxf(to, b->level - 0.08f);
        b->sum = 0;
        line[i] = '0' + (int)(b->level * STEPS + 0.5f);
    }
    line[count] = '\n'; line[count + 1] = 0;
    gathered = 0;
    if (strcmp(line, last)) {
        strcpy(last, line);
        if (fputs(line, stdout) < 0 || fflush(stdout)) pw_main_loop_quit(loop);
    }
    quiet = strspn(line, "0") == (size_t)count;
}
static void process(void *data) {
    struct pw_buffer *b = pw_stream_dequeue_buffer(stream);
    if (!b) return;
    struct spa_data *d = &b->buffer->datas[0];
    if (d->data && d->chunk->size && !(d->chunk->flags & SPA_CHUNK_FLAG_EMPTY)) {
        const float *in = SPA_PTROFF(d->data, d->chunk->offset, float);
        int n = d->chunk->size / sizeof(float), sound = !quiet;
        for (int i = 0; i < n && !sound; i++) sound = fabsf(in[i]) > 1e-4f;
        if (sound) for (int at = 0; at < n; ) {
            int part = SPA_MIN(n - at, FRAME - gathered);
            for (int k = 0; k < count; k++) {
                struct band f = bands[k];
                for (int i = 0; i < part; i++) {
                    float x = in[at + i] + 1e-12f, y = f.b0 * x + f.z1;      /* Never quite 0, which is slow */
                    f.z1 = f.z2 - f.a1 * y; f.z2 = -f.b0 * x - f.a2 * y;
                    float o = f.b0 * y + f.y1;          /* Twice, for a steeper edge */
                    f.y1 = f.y2 - f.a1 * o; f.y2 = -f.b0 * y - f.a2 * o;
                    f.sum += o * o;
                }
                bands[k] = f;
            }
            at += part; gathered += part;
            if (gathered >= FRAME) say();
        }
    }
    pw_stream_queue_buffer(stream, b);
}
/* The output went to sleep or away in the middle of a sound */
static void changed(void *data, enum pw_stream_state old, enum pw_stream_state now, const char *error) {
    if (now == PW_STREAM_STATE_STREAMING) return;
    for (int i = 0; i < count; i++) bands[i].z1 = bands[i].z2 = bands[i].y1 = bands[i].y2 = bands[i].sum = bands[i].level = 0;
    gathered = 0;
    if (!quiet) { gathered = 1; say(); }
    quiet = 1;
}
static void lost(void *data, uint32_t id, int seq, int res, const char *message) { if (id == PW_ID_CORE && res == -EPIPE) pw_main_loop_quit(loop); }
static void stop(void *data, int number) { pw_main_loop_quit(loop); }

int main(int argc, char **argv) {
    count = argc > 1 ? atoi(argv[1]) : 0;
    if (count < 1 || count > MOST) { fprintf(stderr, "slosh-bands COUNT(1-%d) [NODE]\n", MOST); return 2; }
    prctl(PR_SET_PDEATHSIG, SIGTERM);           /* Leaves with Slosh */
    signal(SIGPIPE, SIG_IGN);
    tune();
    pw_init(NULL, NULL);
    loop = pw_main_loop_new(NULL);
    pw_loop_add_signal(pw_main_loop_get_loop(loop), SIGTERM, stop, NULL);
    pw_loop_add_signal(pw_main_loop_get_loop(loop), SIGINT, stop, NULL);
    struct pw_context *context = pw_context_new(pw_main_loop_get_loop(loop), NULL, 0);
    struct pw_core *core = context ? pw_context_connect(context, NULL, 0) : NULL;
    if (!core) { fprintf(stderr, "no PipeWire\n"); return 1; }
    static const struct pw_core_events core_events = { PW_VERSION_CORE_EVENTS, .error = lost };
    struct spa_hook core_hook = {0};
    pw_core_add_listener(core, &core_hook, &core_events, NULL);
    struct pw_properties *p = pw_properties_new(
        PW_KEY_NODE_NAME, "slosh_bands", PW_KEY_NODE_DESCRIPTION, "Slosh visualizer",
        PW_KEY_MEDIA_TYPE, "Audio", PW_KEY_MEDIA_CATEGORY, "Capture", PW_KEY_MEDIA_ROLE, "DSP",
        PW_KEY_STREAM_CAPTURE_SINK, "true", PW_KEY_STREAM_MONITOR, "true", PW_KEY_NODE_PASSIVE, "true",
        PW_KEY_NODE_DONT_RECONNECT, "true", NULL);
    if (argc > 2 && *argv[2]) pw_properties_set(p, PW_KEY_TARGET_OBJECT, argv[2]);
    static const struct pw_stream_events events = { PW_VERSION_STREAM_EVENTS, .process = process, .state_changed = changed };
    struct spa_hook hook = {0};
    stream = pw_stream_new(core, "visualizer", p);
    pw_stream_add_listener(stream, &hook, &events, NULL);
    uint8_t room[512];
    struct spa_pod_builder builder = SPA_POD_BUILDER_INIT(room, sizeof room);
    struct spa_audio_info_raw format = SPA_AUDIO_INFO_RAW_INIT(.format = SPA_AUDIO_FORMAT_F32, .rate = RATE, .channels = 1, .position = { SPA_AUDIO_CHANNEL_MONO });
    const struct spa_pod *params[] = { spa_format_audio_raw_build(&builder, SPA_PARAM_EnumFormat, &format) };
    if (pw_stream_connect(stream, PW_DIRECTION_INPUT, PW_ID_ANY, PW_STREAM_FLAG_AUTOCONNECT | PW_STREAM_FLAG_MAP_BUFFERS, params, 1) < 0) return 1;
    pw_main_loop_run(loop);
    pw_stream_destroy(stream); pw_core_disconnect(core); pw_context_destroy(context); pw_main_loop_destroy(loop); pw_deinit();
    return 0;
}
