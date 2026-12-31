/*
 * Yaksha Linux: shared readers for /proc, /sys and os-release.
 *
 * Everything here reads files directly and never starts another process.
 * Readers return false when a value is not available. Text buffers are always
 * terminated, also on failure.
 */
#ifndef YAKSHA_SYSINFO_H
#define YAKSHA_SYSINFO_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/*
 * Prefix for absolute system paths, empty in normal builds. A test build can
 * point it at a directory that holds sample /proc, /sys and /etc files.
 */
#ifndef YAKSHA_ROOT
#define YAKSHA_ROOT ""
#endif
#define SYSPATH(path) YAKSHA_ROOT path

/* All sizes are in bytes. */
struct meminfo {
    uint64_t total;
    uint64_t available;
    uint64_t swap_total;
    uint64_t swap_free;
};

struct cpuinfo {
    char model[128];
    unsigned int cores;
    unsigned int threads;
};

/* First line of a file, without trailing white space. False when empty. */
bool read_line(const char *path, char *buf, size_t size);

/* A file that holds one unsigned decimal number. */
bool read_number(const char *path, uint64_t *value);

bool read_meminfo(struct meminfo *mem);
bool read_cpuinfo(struct cpuinfo *cpu);
bool read_uptime(uint64_t *seconds);

/* Value of a key in os-release, for example "PRETTY_NAME". */
bool read_os_release(const char *key, char *buf, size_t size);

/* True when the kernel command line contains exactly this option. */
bool cmdline_has(const char *option);

/* "1.5 GiB" */
void format_bytes(uint64_t bytes, char *buf, size_t size);

/* "2 days, 3 hours, 15 mins" */
void format_uptime(uint64_t seconds, char *buf, size_t size);

/* Rounded percentage. Zero when whole is zero. */
unsigned int percent(uint64_t part, uint64_t whole);

#endif
