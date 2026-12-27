// Plays the samples that FFmpeg writes, in step with the pictures the window shows. PulseAudio, or
// PipeWire in its place, says how late a sample will be heard; FFmpeg's own output does not tell.
//
// Descriptor 0 brings the samples: 16 bits, two at a time, 48000 times a second. Descriptor 3 brings
// lines: the time that the first picture counts from, once it is there, and `v` with how loud to be, in
// thousandths. It closes when the window is gone or wants no more.
#define _GNU_SOURCE
#include <stdint.h>

#if defined(__linux__)
#include <dlfcn.h>
#include <fcntl.h>
#include <poll.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

// As in <pulse/simple.h>, which need not be installed.
struct spec { int format; uint32_t rate; uint8_t channels; };
struct attr { uint32_t maxlength, tlength, prebuf, minreq, fragsize; };
typedef void *(*new_fn)(const char *, const char *, int, const char *, const char *, const struct spec *, const void *, const struct attr *, int *);
typedef int (*write_fn)(void *, const void *, size_t, int *);
typedef uint64_t (*latency_fn)(void *, int *);
enum { S16LE = 3, PLAYBACK = 1 };

enum { BLOCK = 960, ROOM = 1 << 21 };       // 5 ms, and 11 s
static const int64_t PER_MS = 192;          // bytes
static const int64_t SHOWN_US = 25000;      // from a picture's time until it is on the screen

static int64_t now_us(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000000ll + t.tv_nsec / 1000;
}

// Nothing to play it on: takes the samples all the same, or FFmpeg would stop.
static int32_t mute(void) {
    static uint8_t some[65536];
    for (;;) {
        struct pollfd p[2] = { { .fd = 3, .events = POLLIN }, { .fd = 0, .events = POLLIN } };
        poll(p, 2, -1);
        char word;
        if (p[0].revents && read(3, &word, 1) <= 0) return 0;
        if (p[1].revents && read(0, some, sizeof some) == 0) return 0;
    }
}

// What the window has said so far.
static int64_t began = 0;                   // the time of the first picture
static int32_t loud = -1;                   // in thousandths, or not known yet

// Reads what is there. False when the window has closed its end.
static int listen_up(void) {
    static int64_t number = 0;
    static char kind = 0;
    char some[64];
    ssize_t n = read(3, some, sizeof some);
    for (ssize_t i = 0; i < n; i++) {
        char c = some[i];
        if (c >= '0' && c <= '9') { if (number < INT64_MAX / 100) number = number * 10 + (c - '0'); continue; }
        if (c == 'v') { kind = c; continue; }
        if (kind == 'v') loud = number > 1000 ? 1000 : (int32_t)number; else if (!began) began = number;
        number = 0;
        kind = 0;
    }
    return n > 0;
}

// `from` to `to` thousandths as loud, evenly over the block: a jump would click.
static const void *scaled(const uint8_t *in, int32_t from, int32_t to) {
    static int16_t out[BLOCK / 2];
    memcpy(out, in, BLOCK);
    for (int i = 0; i < BLOCK / 2; i++) out[i] = (int16_t)(out[i] * (from + (to - from) * i / (BLOCK / 2)) / 1000);
    return out;
}

int32_t seiva_voice(void) {
    void *lib = dlopen("libpulse-simple.so.0", RTLD_NOW);
    if (!lib) return mute();
    new_fn make = (new_fn)dlsym(lib, "pa_simple_new");
    write_fn play = (write_fn)dlsym(lib, "pa_simple_write");
    latency_fn latency = (latency_fn)dlsym(lib, "pa_simple_get_latency");
    if (!make || !play || !latency) return mute();
    // Nobody hears a video that never was loud, and the system need not list it among those that are.
    while (loud < 0) if (!listen_up()) return 0;
    struct spec spec = { S16LE, 48000, 2 };
    struct attr attr = { (uint32_t)-1, 60 * PER_MS, 0, (uint32_t)-1, (uint32_t)-1 };
    int bad = 0;
    void *out = NULL;
    uint8_t *kept = malloc(ROOM);
    static const uint8_t silence[BLOCK];
    if (!kept) return 1;
    size_t from = 0, have = 0;
    int32_t was = 0;                         // how loud the last block ended
    int64_t place = 0, checked = 0;          // how much of the sound has been given, and when that was compared
    int open = 1, joined = 0;
    fcntl(0, F_SETFL, O_NONBLOCK);
    for (;;) {
        // Silence keeps the way to the speaker open and its delay steady until the sound joins in.
        // After that a write waits for room, which sets the pace.
        if (joined && have - from < BLOCK && !open) return 0;
        struct pollfd p[2] = { { .fd = 3, .events = POLLIN }, { .fd = open && have < ROOM ? 0 : -1, .events = POLLIN } };
        if (poll(p, 2, out ? 0 : 20) > 0) {
            if (p[0].revents && !listen_up()) return 0;
            if (p[1].revents) {
                ssize_t n = read(0, kept + have, ROOM - have);
                if (n > 0) have += (size_t)n; else if (n == 0) open = 0;
            }
        }
        if (!out && loud > 0) {
            out = make(NULL, "Seiva", PLAYBACK, NULL, "Seiva", &spec, NULL, &attr, &bad);
            if (!out) return mute();
        }
        if (!out) {
            // Lets go of what would have been heard by now.
            int64_t due = began ? (now_us() - began - SHOWN_US) / 1000 * PER_MS - place : 0;
            if (due > 0) {
                size_t skip = (size_t)due < have - from ? (size_t)due : (have - from) & ~(size_t)3;
                from += skip;
                place += (int64_t)skip;
            }
            if (!open && from == have) return 0;
            if (from > ROOM / 2) { memmove(kept, kept + from, have - from); have -= from; from = 0; }
            continue;
        }
        // The sound card keeps a clock of its own, and a busy computer may leave it without samples.
        if (joined && now_us() > checked + 1000000) {
            checked = now_us();
            int64_t late = (checked + (int64_t)latency(out, &bad) - began - SHOWN_US) / 1000 * PER_MS - place;
            if (late > 60 * PER_MS || late < -60 * PER_MS) joined = 0;
        }
        if (began && !joined && (have - from >= BLOCK || !open)) {
            int64_t lag = (int64_t)latency(out, &bad);
            // Where the picture will be when the next sample is heard.
            int64_t due = (now_us() + lag - began - SHOWN_US) / 1000 * PER_MS - place;
            if (due >= 0) {
                size_t skip = (size_t)due;
                if (skip > have - from) skip = (have - from) & ~(size_t)3;
                from += skip;
                place += (int64_t)skip;
                joined = (int64_t)skip == due;
            }
        }
        const uint8_t *next = silence;
        if (joined && have - from >= BLOCK) { next = kept + from; from += BLOCK; place += BLOCK; }
        if (play(out, was == 1000 && loud == 1000 ? next : scaled(next, was, loud), BLOCK, &bad) < 0) return mute();
        was = loud;
        if (from > ROOM / 2) { memmove(kept, kept + from, have - from); have -= from; from = 0; }
    }
}
#else
int32_t seiva_voice(void) { return 1; }
#endif
