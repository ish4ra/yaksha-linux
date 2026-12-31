/*
 * Yaksha Linux: shared readers for /proc, /sys and os-release.
 */
#include "sysinfo.h"

#include <ctype.h>
#include <errno.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define ARRAY_SIZE(array) (sizeof(array) / sizeof((array)[0]))

/*
 * Drop trailing white space and blank out control characters. Some of these
 * strings are reported by hardware and end up on a terminal.
 */
static void tidy(char *text)
{
    size_t length = strlen(text);

    while (length > 0 && isspace((unsigned char)text[length - 1]))
        text[--length] = '\0';
    for (char *c = text; *c != '\0'; c++) {
        if (iscntrl((unsigned char)*c))
            *c = ' ';
    }
}

bool read_line(const char *path, char *buf, size_t size)
{
    FILE *file = fopen(path, "r");

    buf[0] = '\0';
    if (file == NULL)
        return false;
    /* A failed read leaves the buffer contents undefined. */
    if (fgets(buf, (int)size, file) == NULL)
        buf[0] = '\0';
    fclose(file);
    tidy(buf);
    return buf[0] != '\0';
}

bool read_number(const char *path, uint64_t *value)
{
    char text[32];
    char *end;
    uintmax_t number;

    /* strtoumax() would accept a minus sign and wrap the value around. */
    if (!read_line(path, text, sizeof(text)) || !isdigit((unsigned char)text[0]))
        return false;
    errno = 0;
    number = strtoumax(text, &end, 10);
    if (errno != 0 || *end != '\0')
        return false;
    *value = number;
    return true;
}

bool read_meminfo(struct meminfo *mem)
{
    const struct {
        const char *key;
        uint64_t *value;
    } fields[] = {
        { "MemTotal", &mem->total },
        { "MemAvailable", &mem->available },
        { "SwapTotal", &mem->swap_total },
        { "SwapFree", &mem->swap_free },
    };
    char line[256];
    FILE *file = fopen(SYSPATH("/proc/meminfo"), "r");

    *mem = (struct meminfo){ 0 };
    if (file == NULL)
        return false;

    while (fgets(line, sizeof(line), file) != NULL) {
        char key[32];
        uint64_t kib;

        if (sscanf(line, "%31[^:]: %" SCNu64, key, &kib) != 2)
            continue;
        for (size_t i = 0; i < ARRAY_SIZE(fields); i++) {
            if (strcmp(key, fields[i].key) == 0)
                *fields[i].value = kib * 1024;
        }
    }
    fclose(file);

    /* Containers can report more free than total memory. */
    if (mem->available > mem->total)
        mem->available = mem->total;
    if (mem->swap_free > mem->swap_total)
        mem->swap_free = mem->swap_total;
    return mem->total > 0;
}

/* Remove every occurrence of a piece of text. */
static void remove_all(char *text, const char *piece)
{
    size_t length = strlen(piece);

    for (char *hit = text; (hit = strstr(hit, piece)) != NULL;)
        memmove(hit, hit + length, strlen(hit + length) + 1);
}

/* End the text where a piece of text starts. */
static void cut_at(char *text, const char *piece)
{
    char *hit = strstr(text, piece);

    if (hit != NULL)
        *hit = '\0';
}

static bool cut_suffix(char *text, const char *suffix)
{
    size_t length = strlen(text);
    size_t suffix_length = strlen(suffix);

    if (length < suffix_length || strcmp(text + length - suffix_length, suffix) != 0)
        return false;
    text[length - suffix_length] = '\0';
    return true;
}

/* Turn runs of spaces into one, and drop spaces at both ends. */
static void squeeze_spaces(char *text)
{
    char *out = text;

    for (const char *in = text; *in != '\0'; in++) {
        if (*in != ' ' || (out > text && out[-1] != ' '))
            *out++ = *in;
    }
    if (out > text && out[-1] == ' ')
        out--;
    *out = '\0';
}

/*
 * "12th Gen Intel(R) Core(TM) i7-12700H"           -> "Intel Core i7-12700H"
 * "AMD Ryzen 7 5800X 8-Core Processor"             -> "AMD Ryzen 7 5800X"
 * "Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz"  -> "Intel Xeon Platinum 8370C"
 */
static void shorten_cpu_name(char *name)
{
    char *generation;

    remove_all(name, "(R)");
    remove_all(name, "(r)");
    remove_all(name, "(TM)");
    remove_all(name, "(tm)");
    cut_at(name, " @ ");
    cut_at(name, " w/ ");
    cut_at(name, " with ");
    squeeze_spaces(name);

    cut_suffix(name, " CPU");
    cut_suffix(name, " Processor");
    if (cut_suffix(name, "-Core")) {
        char *count = strrchr(name, ' ');

        if (count != NULL)
            *count = '\0';
    }

    generation = strstr(name, " Gen ");
    if (generation != NULL && isdigit((unsigned char)name[0])) {
        const char *rest = generation + strlen(" Gen ");

        memmove(name, rest, strlen(rest) + 1);
    }
}

/* Split "key<tab>: value" in place. Returns the value, or NULL. */
static char *split_field(char *line)
{
    char *value = strchr(line, ':');

    if (value == NULL)
        return NULL;
    *value++ = '\0';
    tidy(line);
    tidy(value);
    return value + strspn(value, " ");
}

bool read_cpuinfo(struct cpuinfo *cpu)
{
    char line[512];
    uint64_t sockets_seen = 0;
    unsigned long socket = 0;
    FILE *file = fopen(SYSPATH("/proc/cpuinfo"), "r");

    *cpu = (struct cpuinfo){ .model = "Unknown" };
    if (file == NULL)
        return false;

    while (fgets(line, sizeof(line), file) != NULL) {
        const char *value = split_field(line);

        if (value == NULL)
            continue;
        if (strcmp(line, "processor") == 0) {
            cpu->threads++;
        } else if (strcmp(line, "model name") == 0 && cpu->threads <= 1 && value[0] != '\0') {
            snprintf(cpu->model, sizeof(cpu->model), "%s", value);
        } else if (strcmp(line, "physical id") == 0) {
            socket = strtoul(value, NULL, 10);
        } else if (strcmp(line, "cpu cores") == 0 && socket < 64
                   && (sockets_seen & (UINT64_C(1) << socket)) == 0) {
            /* Every thread repeats the core count of its whole socket. */
            sockets_seen |= UINT64_C(1) << socket;
            cpu->cores += (unsigned int)strtoul(value, NULL, 10);
        }
    }
    fclose(file);

    /* Virtual machines may not report cores at all. */
    if (cpu->cores == 0 || cpu->cores > cpu->threads)
        cpu->cores = cpu->threads;
    shorten_cpu_name(cpu->model);
    return cpu->threads > 0;
}

bool read_uptime(uint64_t *seconds)
{
    char line[64];

    /* The first number has a fraction, for example "5025.31 19876.40". */
    if (!read_line(SYSPATH("/proc/uptime"), line, sizeof(line)))
        return false;
    return sscanf(line, "%" SCNu64, seconds) == 1;
}

/* Copy a shell-style value, which may be quoted and have escaped characters. */
static void copy_unquoted(const char *value, char *buf, size_t size)
{
    char quote = (*value == '"' || *value == '\'') ? *value++ : '\0';
    size_t used = 0;

    for (; *value != '\0' && *value != quote && used + 1 < size; value++) {
        if (*value == '\\' && quote != '\'' && value[1] != '\0')
            value++;
        buf[used++] = *value;
    }
    buf[used] = '\0';
}

bool read_os_release(const char *key, char *buf, size_t size)
{
    char line[512];
    size_t key_length = strlen(key);
    FILE *file = fopen(SYSPATH("/etc/os-release"), "r");

    buf[0] = '\0';
    if (file == NULL)
        file = fopen(SYSPATH("/usr/lib/os-release"), "r");
    if (file == NULL)
        return false;

    while (fgets(line, sizeof(line), file) != NULL) {
        if (strncmp(line, key, key_length) == 0 && line[key_length] == '=') {
            tidy(line);
            copy_unquoted(line + key_length + 1, buf, size);
        }
    }
    fclose(file);
    return buf[0] != '\0';
}

bool cmdline_has(const char *option)
{
    char line[4096];
    char *position = NULL;

    if (!read_line(SYSPATH("/proc/cmdline"), line, sizeof(line)))
        return false;
    for (char *word = strtok_r(line, " ", &position); word != NULL;
         word = strtok_r(NULL, " ", &position)) {
        if (strcmp(word, option) == 0)
            return true;
    }
    return false;
}

void format_bytes(uint64_t bytes, char *buf, size_t size)
{
    static const char *const units[] = { "B", "KiB", "MiB", "GiB", "TiB", "PiB" };
    double value = (double)bytes;
    size_t unit = 0;

    /* 1023.95 would be printed as 1024.0, so move on to the next unit. */
    while (value >= 1023.95 && unit + 1 < ARRAY_SIZE(units)) {
        value /= 1024.0;
        unit++;
    }
    snprintf(buf, size, "%.*f %s", unit < 2 ? 0 : 1, value, units[unit]);
}

void format_uptime(uint64_t seconds, char *buf, size_t size)
{
    const uint64_t days = seconds / 86400;
    const uint64_t hours = seconds / 3600 % 24;
    const uint64_t minutes = seconds / 60 % 60;

    if (days > 0) {
        snprintf(buf, size, "%" PRIu64 " day%s, %" PRIu64 " hour%s, %" PRIu64 " min%s",
                 days, days == 1 ? "" : "s", hours, hours == 1 ? "" : "s",
                 minutes, minutes == 1 ? "" : "s");
    } else if (hours > 0) {
        snprintf(buf, size, "%" PRIu64 " hour%s, %" PRIu64 " min%s",
                 hours, hours == 1 ? "" : "s", minutes, minutes == 1 ? "" : "s");
    } else if (minutes > 0) {
        snprintf(buf, size, "%" PRIu64 " min%s", minutes, minutes == 1 ? "" : "s");
    } else {
        snprintf(buf, size, "%" PRIu64 " sec%s", seconds, seconds == 1 ? "" : "s");
    }
}

unsigned int percent(uint64_t part, uint64_t whole)
{
    return whole == 0 ? 0 : (unsigned int)((part * 100 + whole / 2) / whole);
}
