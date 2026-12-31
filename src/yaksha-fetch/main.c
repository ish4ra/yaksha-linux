/*
 * yaksha-fetch: system summary beside the Yaksha mask.
 *
 * Reads /proc and os-release directly and starts no other process, so it is
 * quick enough to run in every new terminal.
 */
#include "sysinfo.h"
#include "term.h"

#include <limits.h>
#include <pwd.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/utsname.h>
#include <unistd.h>

#define ARRAY_SIZE(array) (sizeof(array) / sizeof((array)[0]))

/*
 * One string per row. "$1" switches to crimson and "$2" to gold. The Makefile
 * generates this file from branding/ascii/yaksha-ascii.txt.
 */
static const char *const emblem[] = {
#include "emblem.inc"
};

enum {
    EMBLEM_WIDTH = 36,
    MARGIN = 2,
    GAP = 3,
    LABEL_WIDTH = 8,
    MIN_INFO_WIDTH = 32, /* with less room than this, leave out the emblem */
    VALUE_SIZE = 160,
};

struct field {
    const char *label;
    char value[VALUE_SIZE];
};

struct summary {
    char user[64];
    struct utsname system;
    struct field fields[7];
};

static const char *base_name(const char *path)
{
    const char *slash = strrchr(path, '/');

    return slash == NULL ? path : slash + 1;
}

static void describe_cpu(char *buf, size_t size, int width)
{
    struct cpuinfo cpu;

    read_cpuinfo(&cpu);
    snprintf(buf, size, "%s (%uC/%uT)", cpu.model, cpu.cores, cpu.threads);
    /* The model matters more than the core count when both do not fit. */
    if (cpu.threads == 0 || strlen(buf) > (size_t)width)
        snprintf(buf, size, "%s", cpu.model);
}

static void describe_memory(char *buf, size_t size)
{
    struct meminfo mem;
    char used[16];
    char total[16];

    if (!read_meminfo(&mem)) {
        snprintf(buf, size, "Unknown");
        return;
    }
    format_bytes(mem.total - mem.available, used, sizeof(used));
    format_bytes(mem.total, total, sizeof(total));
    snprintf(buf, size, "%s / %s (%u%%)", used, total,
             percent(mem.total - mem.available, mem.total));
}

static void describe_shell(char *buf, size_t size, const struct passwd *user)
{
    const char *shell = getenv("SHELL");

    if ((shell == NULL || shell[0] == '\0') && user != NULL)
        shell = user->pw_shell;
    snprintf(buf, size, "%s", shell == NULL || shell[0] == '\0' ? "Unknown" : base_name(shell));
}

static void describe_desktop(char *buf, size_t size)
{
    const char *desktop = getenv("XDG_CURRENT_DESKTOP");

    if (desktop == NULL || desktop[0] == '\0')
        desktop = "Console";
    else if (strcasecmp(desktop, "XFCE") == 0)
        desktop = "XFCE4 (xfwm4)";
    else if (strcasecmp(desktop, "i3") == 0)
        desktop = "i3wm";
    snprintf(buf, size, "%s", desktop);
}

static void collect(struct summary *summary, int value_width)
{
    const struct passwd *user = getpwuid(geteuid());
    struct field *field = summary->fields;
    uint64_t uptime;

    snprintf(summary->user, sizeof(summary->user), "%s", user == NULL ? "user" : user->pw_name);
    if (uname(&summary->system) != 0)
        memset(&summary->system, 0, sizeof(summary->system));

    field->label = "OS";
    if (!read_os_release("PRETTY_NAME", field->value, VALUE_SIZE))
        snprintf(field->value, VALUE_SIZE, "Linux");
    field++;

    field->label = "Kernel";
    snprintf(field->value, VALUE_SIZE, "%s %s", summary->system.release, summary->system.machine);
    field++;

    field->label = "Uptime";
    if (read_uptime(&uptime))
        format_uptime(uptime, field->value, VALUE_SIZE);
    else
        snprintf(field->value, VALUE_SIZE, "Unknown");
    field++;

    field->label = "CPU";
    describe_cpu(field->value, VALUE_SIZE, value_width);
    field++;

    field->label = "Memory";
    describe_memory(field->value, VALUE_SIZE);
    field++;

    field->label = "Shell";
    describe_shell(field->value, VALUE_SIZE, user);
    field++;

    field->label = "DE/WM";
    describe_desktop(field->value, VALUE_SIZE);
}

static void print_spaces(int count)
{
    while (count-- > 0)
        putchar(' ');
}

static void print_emblem_row(const char *row, const struct colors *colors)
{
    int width = 0;

    for (; *row != '\0'; row++) {
        if (row[0] == '$' && (row[1] == '1' || row[1] == '2')) {
            fputs(row[1] == '1' ? colors->crimson : colors->gold, stdout);
            row++;
        } else {
            putchar(*row);
            width++;
        }
    }
    fputs(colors->reset, stdout);
    print_spaces(EMBLEM_WIDTH - width);
}

/* Print a value, shortened with "..." when it is wider than the terminal. */
static void print_value(const char *value, int width)
{
    size_t length = strlen(value);

    if (width > 0 && length <= (size_t)width) {
        fputs(value, stdout);
        return;
    }
    length = width > 3 ? (size_t)width - 3 : 0;
    /* Do not cut a UTF-8 character in half. */
    while (length > 0 && ((unsigned char)value[length] & 0xC0) == 0x80)
        length--;
    printf("%.*s...", (int)length, value);
}

/* The palette from the Design System, or the 16-color set. */
static void print_swatches(enum color_mode mode)
{
    static const char *const brand[] = {
        "26;26;36", "142;18;48", "225;29;72", "255;42;84", "212;175;55", "245;196;81",
    };

    if (mode == COLOR_24BIT) {
        for (size_t i = 0; i < ARRAY_SIZE(brand); i++)
            printf("\033[48;2;%sm    ", brand[i]);
    } else if (mode == COLOR_16) {
        for (int i = 0; i < 8; i++)
            printf("\033[%dm   ", 40 + i);
    }
    if (mode != COLOR_NONE)
        fputs("\033[0m", stdout);
}

/* Rows: title, rule, fields, blank, swatches. */
static void print_info_row(const struct summary *summary, size_t row, int width,
                           enum color_mode mode, const struct colors *colors)
{
    const size_t field_count = ARRAY_SIZE(summary->fields);
    const int user_length = (int)strlen(summary->user);

    if (row == 0) {
        printf("%s%s%s%s@%s%s", colors->bold, colors->crimson, summary->user, colors->reset,
               colors->bold, colors->gold);
        print_value(summary->system.nodename, width - user_length - 1);
        fputs(colors->reset, stdout);
    } else if (row == 1) {
        const int length = user_length + 1 + (int)strlen(summary->system.nodename);

        fputs(colors->muted, stdout);
        for (int i = 0; i < length && i < width; i++)
            putchar('-');
        fputs(colors->reset, stdout);
    } else if (row < 2 + field_count) {
        const struct field *field = &summary->fields[row - 2];

        printf("%s%-*s%s", colors->muted, LABEL_WIDTH, field->label, colors->reset);
        print_value(field->value, width - LABEL_WIDTH);
    } else if (row == 3 + field_count) {
        print_swatches(mode);
    }
}

static void print_summary(const struct summary *summary, bool with_emblem, int width,
                          enum color_mode mode)
{
    const struct colors colors = term_colors(mode);
    const size_t info_rows = ARRAY_SIZE(summary->fields) + (mode == COLOR_NONE ? 2 : 4);
    const size_t emblem_rows = with_emblem ? ARRAY_SIZE(emblem) : 0;
    const size_t rows = emblem_rows > info_rows ? emblem_rows : info_rows;
    const size_t first = (rows - info_rows) / 2;

    putchar('\n');
    for (size_t row = 0; row < rows; row++) {
        print_spaces(MARGIN);
        if (with_emblem) {
            print_emblem_row(row < emblem_rows ? emblem[row] : "", &colors);
            print_spaces(GAP);
        }
        if (row >= first && row < first + info_rows)
            print_info_row(summary, row - first, width, mode, &colors);
        putchar('\n');
    }
    putchar('\n');
}

static void print_usage(FILE *stream)
{
    fputs("Usage: yaksha-fetch [--no-logo]\n"
          "\n"
          "Show a summary of this system beside the Yaksha mask.\n"
          "\n"
          "  --no-logo  Leave out the mask\n"
          "  --help     Show this text\n",
          stream);
}

int main(int argc, char **argv)
{
    bool with_emblem = true;
    int columns;
    int width = INT_MAX; /* room for the text beside the emblem */
    struct summary summary = { 0 };

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--no-logo") == 0) {
            with_emblem = false;
        } else if (strcmp(argv[i], "--help") == 0 || strcmp(argv[i], "-h") == 0) {
            print_usage(stdout);
            return finish_output("yaksha-fetch");
        } else {
            fprintf(stderr, "yaksha-fetch: unknown option '%s'\n", argv[i]);
            print_usage(stderr);
            return 2;
        }
    }

    /* One write for the whole picture, instead of one for each line. */
    setvbuf(stdout, NULL, _IOFBF, 16384);

    columns = term_columns();
    if (columns > 0) {
        width = columns - MARGIN;
        if (width - EMBLEM_WIDTH - GAP < MIN_INFO_WIDTH)
            with_emblem = false;
        if (with_emblem)
            width -= EMBLEM_WIDTH + GAP;
        if (width <= LABEL_WIDTH)
            width = LABEL_WIDTH + 1;
    }

    collect(&summary, width - LABEL_WIDTH);
    print_summary(&summary, with_emblem, width, term_color_mode());
    return finish_output("yaksha-fetch");
}
