// Plays the samples that FFmpeg writes, in step with the pictures the window shows. PulseAudio, or
// PipeWire in its place, says how late a sample will be heard; FFmpeg's own output does not tell.
//
// Descriptor 0 brings the samples: 16 bits, two at a time, 48000 times a second. Descriptor 3 brings a
// line once the first picture is there, with the time it counts from, and closes when the window is gone or wants no more.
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

int32_t seiva_voice(void) {
    void *lib = dlopen("libpulse-simple.so.0", RTLD_NOW);
    if (!lib) return mute();
    new_fn make = (new_fn)dlsym(lib, "pa_simple_new");
    write_fn play = (write_fn)dlsym(lib, "pa_simple_write");
    latency_fn latency = (latency_fn)dlsym(lib, "pa_simple_get_latency");
    if (!make || !play || !latency) return mute();
    struct spec spec = { S16LE, 48000, 2 };
    struct attr attr = { (uint32_t)-1, 60 * PER_MS, 0, (uint32_t)-1, (uint32_t)-1 };
    int bad = 0;
    void *out = make(NULL, "Seiva", PLAYBACK, NULL, "Seiva", &spec, NULL, &attr, &bad);
    if (!out) return mute();
    uint8_t *kept = malloc(ROOM);
    static const uint8_t silence[BLOCK];
    if (!kept) return 1;
    size_t from = 0, have = 0;
    int64_t began = 0, told = 0;             // the time of the first picture, and what has been read of it
    int64_t place = 0, checked = 0;          // how much of the sound has been given, and when that was compared
    int open = 1, joined = 0;
    fcntl(0, F_SETFL, O_NONBLOCK);
    for (;;) {
        // Silence keeps the way to the speaker open and its delay steady until the sound joins in.
        // After that a write waits for room, which sets the pace.
        if (joined && have - from < BLOCK && !open) return 0;
        struct pollfd p[2] = { { .fd = 3, .events = POLLIN }, { .fd = open && have < ROOM ? 0 : -1, .events = POLLIN } };
        if (poll(p, 2, 0) > 0) {
            if (p[0].revents) {
                char word;
                if (read(3, &word, 1) <= 0) return 0;
                if (word >= '0' && word <= '9' && told < INT64_MAX / 100) told = told * 10 + (word - '0');
                else if (!began) began = told;
            }
            if (p[1].revents) {
                ssize_t n = read(0, kept + have, ROOM - have);
                if (n > 0) have += (size_t)n; else if (n == 0) open = 0;
            }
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
        if (play(out, next, BLOCK, &bad) < 0) return mute();
        if (from > ROOM / 2) { memmove(kept, kept + from, have - from); have -= from; from = 0; }
    }
}
#else
int32_t seiva_voice(void) { return 1; }
#endif
