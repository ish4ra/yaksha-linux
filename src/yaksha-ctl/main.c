/*
 * yaksha-ctl: system status, hardware and release information.
 *
 * Reads /proc, /sys and os-release directly. It changes nothing, so it needs
 * no special rights.
 */
#include "sysinfo.h"
#include "term.h"

#include <dirent.h>
#include <inttypes.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/utsname.h>
#include <unistd.h>

#define ARRAY_SIZE(array) (sizeof(array) / sizeof((array)[0]))

#define BLOCK_DIR SYSPATH("/sys/block")
#define NET_DIR SYSPATH("/sys/class/net")
#define ZRAM_DIR BLOCK_DIR "/zram0"
#define CPUFREQ_DIR SYSPATH("/sys/devices/system/cpu/cpu0/cpufreq")

/* The kernel reports disk sizes in units of 512 bytes, whatever the disk uses. */
enum { SECTOR_SIZE = 512 };

static struct colors colors;

static void print_heading(const char *text)
{
    printf("%s%s%s%s\n", colors.bold, colors.crimson, text, colors.reset);
}

__attribute__((format(printf, 2, 3)))
static void print_field(const char *label, const char *format, ...)
{
    va_list arguments;

    printf("  %s%-12s%s", colors.muted, label, colors.reset);
    va_start(arguments, format);
    vprintf(format, arguments);
    va_end(arguments);
    putchar('\n');
}

/* "Yaksha Linux 0.1.0 (Obsidian Forge)" */
static void print_os_heading(void)
{
    char name[64];
    char version[64];
    char text[sizeof(name) + sizeof(version) + 1];

    if (!read_os_release("NAME", name, sizeof(name)))
        snprintf(name, sizeof(name), "Linux");
    if (read_os_release("VERSION", version, sizeof(version)))
        snprintf(text, sizeof(text), "%s %s", name, version);
    else
        snprintf(text, sizeof(text), "%s", name);
    print_heading(text);
}

static void print_kernel(void)
{
    struct utsname system;

    if (uname(&system) == 0)
        print_field("Kernel", "%s %s", system.release, system.machine);
    else
        print_field("Kernel", "unknown");
}

/* ------------------------------------------------------------------------- */
/* status                                                                    */
/* ------------------------------------------------------------------------- */

static void print_mode(void)
{
    if (!cmdline_has("boot=live"))
        print_field("Mode", "Installed");
    else if (cmdline_has("toram"))
        print_field("Mode", "Live, running from RAM. Changes are lost at shutdown");
    else
        print_field("Mode", "Live. Changes are lost at shutdown");
}

static void print_memory(void)
{
    struct meminfo mem;
    char used[16];
    char total[16];

    if (!read_meminfo(&mem)) {
        print_field("Memory", "unknown");
        return;
    }
    format_bytes(mem.total - mem.available, used, sizeof(used));
    format_bytes(mem.total, total, sizeof(total));
    print_field("Memory", "%s used of %s (%u%%)", used, total,
                percent(mem.total - mem.available, mem.total));

    if (mem.swap_total == 0) {
        print_field("Swap", "none");
        return;
    }
    format_bytes(mem.swap_total - mem.swap_free, used, sizeof(used));
    format_bytes(mem.swap_total, total, sizeof(total));
    print_field("Swap", "%s used of %s (%u%%)", used, total,
                percent(mem.swap_total - mem.swap_free, mem.swap_total));
}

/* The kernel marks the active choice: "lzo-rle lz4 [zstd]". */
static void read_zram_algorithm(char *buf, size_t size)
{
    char line[128];
    char *start;
    char *end;

    snprintf(buf, size, "unknown algorithm");
    if (!read_line(ZRAM_DIR "/comp_algorithm", line, sizeof(line)))
        return;
    start = strchr(line, '[');
    end = start == NULL ? NULL : strchr(start, ']');
    if (end != NULL) {
        *end = '\0';
        snprintf(buf, size, "%s", start + 1);
    }
}

static void print_zram(void)
{
    char algorithm[32];
    char line[256];
    char size[16];
    char stored[16];
    char resident[16];
    uint64_t disk_size;
    uint64_t original = 0;
    uint64_t compressed = 0;
    uint64_t memory_used = 0;

    if (!read_number(ZRAM_DIR "/disksize", &disk_size) || disk_size == 0) {
        print_field("zRAM", "not active");
        return;
    }
    read_zram_algorithm(algorithm, sizeof(algorithm));
    format_bytes(disk_size, size, sizeof(size));
    print_field("zRAM", "%s, %s device", algorithm, size);

    /* mm_stat: original size, compressed size, memory used with overhead, ... */
    if (!read_line(ZRAM_DIR "/mm_stat", line, sizeof(line))
        || sscanf(line, "%" SCNu64 " %" SCNu64 " %" SCNu64,
                  &original, &compressed, &memory_used) != 3)
        return;

    /* An unused swap device holds only its header, which has no useful ratio. */
    if (original < 1024 * 1024 || compressed == 0) {
        print_field("", "empty");
        return;
    }
    format_bytes(original, stored, sizeof(stored));
    format_bytes(memory_used, resident, sizeof(resident));
    print_field("", "%s stored in %s of RAM, compressed %.1f:1", stored, resident,
                (double)original / (double)compressed);
}

static void print_governor(void)
{
    char governor[32];
    char driver[32];

    if (!read_line(CPUFREQ_DIR "/scaling_governor", governor, sizeof(governor)))
        print_field("Governor", "not available on this machine");
    else if (read_line(CPUFREQ_DIR "/scaling_driver", driver, sizeof(driver)))
        print_field("Governor", "%s (%s driver)", governor, driver);
    else
        print_field("Governor", "%s", governor);
}

static void show_status(void)
{
    uint64_t seconds;
    char uptime[64] = "unknown";

    print_os_heading();
    print_kernel();
    print_mode();
    if (read_uptime(&seconds))
        format_uptime(seconds, uptime, sizeof(uptime));
    print_field("Uptime", "%s", uptime);
    print_memory();
    print_zram();
    print_governor();
}

/* ------------------------------------------------------------------------- */
/* hw                                                                        */
/* ------------------------------------------------------------------------- */

static bool starts_with(const char *text, const char *prefix)
{
    return strncmp(text, prefix, strlen(prefix)) == 0;
}

/*
 * Readers for one entry of a /sys directory. The file is relative to the entry,
 * for example "/device/model". An empty string means the entry itself.
 */
static bool device_path(char *buf, size_t size, const char *dir, const char *name,
                        const char *file)
{
    int length = snprintf(buf, size, "%s/%s%s", dir, name, file);

    return length > 0 && (size_t)length < size;
}

static bool device_line(const char *dir, const char *name, const char *file, char *buf,
                        size_t size)
{
    char path[512];

    buf[0] = '\0';
    return device_path(path, sizeof(path), dir, name, file) && read_line(path, buf, size);
}

static bool device_number(const char *dir, const char *name, const char *file, uint64_t *value)
{
    char path[512];

    return device_path(path, sizeof(path), dir, name, file) && read_number(path, value);
}

static bool device_has(const char *dir, const char *name, const char *file)
{
    char path[512];

    return device_path(path, sizeof(path), dir, name, file) && access(path, F_OK) == 0;
}

/* Target of a symbolic link. */
static bool device_link(const char *dir, const char *name, const char *file, char *buf,
                        size_t size)
{
    char path[512];
    ssize_t length = -1;

    if (device_path(path, sizeof(path), dir, name, file))
        length = readlink(path, buf, size - 1);
    buf[length < 0 ? 0 : length] = '\0';
    return length > 0;
}

/* Leave out virtual block devices: loop mounts, RAM disks, zRAM, LVM and LUKS. */
static int is_disk(const struct dirent *entry)
{
    static const char *const hidden[] = { ".", "loop", "ram", "zram", "dm-" };

    for (size_t i = 0; i < ARRAY_SIZE(hidden); i++) {
        if (starts_with(entry->d_name, hidden[i]))
            return 0;
    }
    return 1;
}

static const char *disk_kind(const char *name)
{
    char link[512];
    uint64_t rotational;

    if (starts_with(name, "nvme"))
        return "NVMe SSD";
    if (starts_with(name, "mmcblk"))
        return "SD or eMMC";
    if (starts_with(name, "sr"))
        return "Optical";
    if (starts_with(name, "vd"))
        return "Virtual";
    /* The entry links to a path that names every bus on the way to the disk. */
    if (device_link(BLOCK_DIR, name, "", link, sizeof(link)) && strstr(link, "/usb") != NULL)
        return "USB";
    if (device_number(BLOCK_DIR, name, "/queue/rotational", &rotational))
        return rotational != 0 ? "Hard disk" : "SSD";
    return "Disk";
}

static void print_disk(const char *name)
{
    uint64_t sectors;
    char size[16];
    char model[64];

    /* An empty card reader or optical drive has no size. */
    if (!device_number(BLOCK_DIR, name, "/size", &sectors))
        return;
    if (sectors == 0)
        snprintf(size, sizeof(size), "no medium");
    else
        format_bytes(sectors * SECTOR_SIZE, size, sizeof(size));

    if (!device_line(BLOCK_DIR, name, "/device/model", model, sizeof(model)))
        device_line(BLOCK_DIR, name, "/device/name", model, sizeof(model));
    print_field(name, "%-10s  %-10s  %s", size, disk_kind(name), model);
}

static int is_physical_network(const struct dirent *entry)
{
    return entry->d_name[0] != '.' && strcmp(entry->d_name, "lo") != 0;
}

static const char *network_kind(const char *name)
{
    if (device_has(NET_DIR, name, "/wireless") || device_has(NET_DIR, name, "/phy80211"))
        return "Wi-Fi";
    if (device_has(NET_DIR, name, "/device"))
        return "Ethernet";
    return "Virtual";
}

static void print_network(const char *name)
{
    char state[16];
    char address[32];
    char link[512];
    char speed[32] = "";
    const char *driver = "";
    uint64_t megabits;

    if (!device_line(NET_DIR, name, "/operstate", state, sizeof(state)))
        snprintf(state, sizeof(state), "unknown");
    device_line(NET_DIR, name, "/address", address, sizeof(address));
    if (device_link(NET_DIR, name, "/device/driver", link, sizeof(link))) {
        const char *slash = strrchr(link, '/');

        driver = slash == NULL ? link : slash + 1;
    }
    /* Reading the speed fails while the link is down. */
    if (device_number(NET_DIR, name, "/speed", &megabits))
        snprintf(speed, sizeof(speed), "  %" PRIu64 " Mb/s", megabits);
    print_field(name, "%-10s  %-10s  %-17s  %s%s", network_kind(name), state, address, driver,
                speed);
}

/* Print every entry of a /sys directory in name order. */
static void print_devices(const char *dir, int (*filter)(const struct dirent *),
                          void (*print)(const char *))
{
    struct dirent **entries = NULL;
    int count = scandir(dir, &entries, filter, alphasort);

    if (count <= 0)
        print_field("", "none found");
    for (int i = 0; i < count; i++) {
        print(entries[i]->d_name);
        free(entries[i]);
    }
    free(entries);
}

static void show_hardware(void)
{
    struct cpuinfo cpu;
    struct meminfo mem;
    char total[16] = "unknown";

    read_cpuinfo(&cpu);
    print_heading("Processor");
    print_field("Model", "%s", cpu.model);
    print_field("Cores", "%u", cpu.cores);
    print_field("Threads", "%u", cpu.threads);

    if (read_meminfo(&mem))
        format_bytes(mem.total, total, sizeof(total));
    print_heading("Memory");
    print_field("Total", "%s", total);

    print_heading("Disks");
    print_devices(BLOCK_DIR, is_disk, print_disk);

    print_heading("Network");
    print_devices(NET_DIR, is_physical_network, print_network);
}

/* ------------------------------------------------------------------------- */
/* version                                                                   */
/* ------------------------------------------------------------------------- */

static void show_version(void)
{
    static const struct {
        const char *label;
        const char *key;
    } fields[] = {
        { "Codename", "VERSION_CODENAME" },
        { "Build", "BUILD_ID" },
        { "Debian base", "DEBIAN_CODENAME" },
        { "Home page", "HOME_URL" },
    };
    char value[128];

    print_os_heading();
    print_kernel();
    for (size_t i = 0; i < ARRAY_SIZE(fields); i++) {
        if (read_os_release(fields[i].key, value, sizeof(value)))
            print_field(fields[i].label, "%s", value);
    }
}

/* ------------------------------------------------------------------------- */

static const struct command {
    const char *name;
    const char *summary;
    void (*run)(void);
} commands[] = {
    { "status", "Release, kernel, live mode, memory, zRAM and CPU governor", show_status },
    { "hw", "Processor, memory, disks and network interfaces", show_hardware },
    { "version", "Release information", show_version },
};

static void print_usage(FILE *stream)
{
    fputs("Usage: yaksha-ctl <command>\n\nCommands:\n", stream);
    for (size_t i = 0; i < ARRAY_SIZE(commands); i++)
        fprintf(stream, "  %-9s %s\n", commands[i].name, commands[i].summary);
    fputs("  help      Show this text\n", stream);
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        print_usage(stderr);
        return 2;
    }
    if (strcmp(argv[1], "help") == 0 || strcmp(argv[1], "--help") == 0
        || strcmp(argv[1], "-h") == 0) {
        print_usage(stdout);
        return finish_output("yaksha-ctl");
    }

    colors = term_colors(term_color_mode());
    for (size_t i = 0; i < ARRAY_SIZE(commands); i++) {
        if (strcmp(argv[1], commands[i].name) == 0) {
            commands[i].run();
            return finish_output("yaksha-ctl");
        }
    }

    fprintf(stderr, "yaksha-ctl: unknown command '%s'\n", argv[1]);
    print_usage(stderr);
    return 2;
}
