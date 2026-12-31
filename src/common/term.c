/*
 * Yaksha Linux: terminal colors and size for standard output.
 *
 * The values are the text colors from branding/DESIGN_SYSTEM.md.
 */
#include "term.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

enum color_mode term_color_mode(void)
{
    const char *no_color = getenv("NO_COLOR");
    const char *term = getenv("TERM");
    const char *colorterm = getenv("COLORTERM");

    if (!isatty(STDOUT_FILENO) || (no_color != NULL && no_color[0] != '\0'))
        return COLOR_NONE;
    if (term == NULL || strcmp(term, "dumb") == 0)
        return COLOR_NONE;
    if (colorterm != NULL
        && (strcmp(colorterm, "truecolor") == 0 || strcmp(colorterm, "24bit") == 0))
        return COLOR_24BIT;
    return COLOR_16;
}

struct colors term_colors(enum color_mode mode)
{
    switch (mode) {
    case COLOR_24BIT:
        return (struct colors){
            .crimson = "\033[38;2;255;42;84m",
            .gold = "\033[38;2;245;196;81m",
            .muted = "\033[38;2;148;163;184m",
            .bold = "\033[1m",
            .reset = "\033[0m",
        };
    case COLOR_16:
        return (struct colors){
            .crimson = "\033[91m",
            .gold = "\033[93m",
            .muted = "\033[37m",
            .bold = "\033[1m",
            .reset = "\033[0m",
        };
    case COLOR_NONE:
        break;
    }
    return (struct colors){ .crimson = "", .gold = "", .muted = "", .bold = "", .reset = "" };
}

int term_columns(void)
{
    struct winsize size = { 0 };

    if (!isatty(STDOUT_FILENO) || ioctl(STDOUT_FILENO, TIOCGWINSZ, &size) != 0)
        return 0;
    return size.ws_col;
}

int finish_output(const char *program)
{
    if (fflush(stdout) != 0 || ferror(stdout)) {
        fprintf(stderr, "%s: cannot write output\n", program);
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
