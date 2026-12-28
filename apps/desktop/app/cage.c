// Shuts this process in before it becomes FFmpeg, which reads whatever a page points it at.
//
// Landlock leaves it a few folders to read and nothing to write. Seccomp takes away the calls that
// reach other programs. Neither needs a privilege or another program. Both last through `exec`.
#define _GNU_SOURCE
#include <stddef.h>
#include <stdint.h>

#if defined(__linux__) && (defined(__x86_64__) || defined(__aarch64__))
#include <errno.h>
#include <fcntl.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>

// The kernel's own numbers: older headers lack some of them.
enum { LL_CREATE = 444, LL_ADD = 445, LL_RESTRICT = 446 };
enum { FS_EXECUTE = 1, FS_READ_FILE = 4, FS_READ_DIR = 8 };
struct ruleset { uint64_t fs, net, scoped; };
struct __attribute__((packed)) beneath { uint64_t access; int32_t fd; };
struct to_port { uint64_t access, port; };

static int allow(char *paths, size_t len, uint32_t port) {
    long abi = syscall(LL_CREATE, NULL, 0, 1);
    if (abi < 1) return -1;
    // Every right the kernel knows is refused, unless a rule below gives it back.
    struct ruleset r = { .fs = (1ull << 13) - 1 };
    if (abi >= 2) r.fs |= 1ull << 13;            // moving files between folders
    if (abi >= 3) r.fs |= 1ull << 14;            // cutting files short
    if (abi >= 5) r.fs |= 1ull << 15;            // device controls
    if (abi >= 4) r.net = 3;                     // waiting for connections, and making them
    if (abi >= 6) r.scoped = 3;                  // abstract sockets and signals
    size_t size = abi >= 6 ? 24 : abi >= 4 ? 16 : 8;
    int rules = (int)syscall(LL_CREATE, &r, size, 0);
    if (rules < 0) return -1;
    for (size_t at = 0; at < len;) {
        char *end = memchr(paths + at, '\n', len - at);
        if (!end) break;
        *end = 0;
        int fd = open(paths + at, O_PATH | O_CLOEXEC);
        at = (size_t)(end - paths) + 1;
        if (fd < 0) continue; // Not every system has every one of them.
        struct stat st;
        struct beneath b = { FS_EXECUTE | FS_READ_FILE, fd };
        int bad = fstat(fd, &st);
        if (!bad && S_ISDIR(st.st_mode)) b.access |= FS_READ_DIR;
        if (!bad) bad = (int)syscall(LL_ADD, rules, 1, &b, 0);
        close(fd);
        if (bad) { close(rules); return -1; }
    }
    struct to_port ours = { 2, port };
    if (port && abi >= 4 && syscall(LL_ADD, rules, 2, &ours, 0)) { close(rules); return -1; }
    int bad = (int)syscall(LL_RESTRICT, rules, 0);
    close(rules);
    return bad;
}

#define AT(field) (uint32_t)offsetof(struct seccomp_data, field)
#define DENY(call) BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_##call, 0, 1), BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EPERM)

static int filter_calls(int network) {
    struct sock_filter f[] = {
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, AT(arch)),
#ifdef __x86_64__
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AUDIT_ARCH_X86_64, 1, 0),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS),
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, AT(nr)),
        // The x32 calls are the same ones under other numbers.
        BPF_JUMP(BPF_JMP | BPF_JGE | BPF_K, 0x40000000, 0, 1),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS),
#else
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AUDIT_ARCH_AARCH64, 1, 0),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS),
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, AT(nr)),
#endif
        DENY(ptrace), DENY(process_vm_readv), DENY(process_vm_writev), DENY(kill), DENY(tkill),
        DENY(rt_sigqueueinfo), DENY(rt_tgsigqueueinfo), DENY(pidfd_open), DENY(pidfd_getfd), DENY(pidfd_send_signal),
        DENY(unshare), DENY(setns), DENY(mount), DENY(umount2), DENY(pivot_root), DENY(chroot),
        DENY(open_tree), DENY(move_mount), DENY(fsopen), DENY(fsconfig), DENY(fsmount), DENY(fspick),
        DENY(bpf), DENY(perf_event_open), DENY(userfaultfd), DENY(add_key), DENY(request_key), DENY(keyctl),
        DENY(io_uring_setup), DENY(io_uring_enter), DENY(io_uring_register), DENY(open_by_handle_at),
        DENY(shmget), DENY(shmat), DENY(msgget), DENY(semget), DENY(listen), DENY(socketpair),
        // Threads of its own may be signalled. The number stays the same through `exec`.
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_tgkill, 0, 4),
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, AT(args[0])),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, (uint32_t)getpid(), 0, 1),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EPERM),
        // Only connections over IP, or none: PulseAudio, D-Bus and X11 are reached by local sockets.
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_socket, 0, 8),
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, AT(args[1])),
        BPF_STMT(BPF_ALU | BPF_AND | BPF_K, 0xf),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, network ? SOCK_STREAM : 0xff, 0, 3),
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, AT(args[0])),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AF_INET, 2, 0),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AF_INET6, 1, 0),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EAFNOSUPPORT),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
    };
    struct sock_fprog p = { sizeof f / sizeof *f, f };
    return prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &p, 0, 0);
}

static int limit(int what, rlim_t most) {
    struct rlimit r = { most, most };
    return setrlimit(what, &r);
}

// `paths` may be read, each ending in a line break. `port` is the one it may connect to, or 0 for none.
// Before Linux 6.7 that cannot be told apart from others, and it may connect anywhere. 0 when shut in; anything else must not go on.
int32_t seiva_cage(uint8_t *paths, size_t len, uint32_t port) {
    if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0)) return -1;
    // A picture bomb ends FFmpeg, not the computer's memory.
    if (limit(RLIMIT_DATA, 2ull << 30) || limit(RLIMIT_CORE, 0) || limit(RLIMIT_FSIZE, 0)) return -1;
    if (allow((char *)paths, len, port)) return -1;
    return filter_calls(port != 0);
}
#else
int32_t seiva_cage(uint8_t *paths, size_t len, uint32_t port) { (void)paths; (void)len; (void)port; return -1; }
#endif
