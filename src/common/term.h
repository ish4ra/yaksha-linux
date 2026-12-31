/*
 * Yaksha Linux: terminal colors and size for standard output.
 */
#ifndef YAKSHA_TERM_H
#define YAKSHA_TERM_H

enum color_mode {
    COLOR_NONE,
    COLOR_16,
    COLOR_24BIT,
};

/* Escape sequences. All of them are empty strings in COLOR_NONE. */
struct colors {
    const char *crimson;
    const char *gold;
    const char *muted;
    const char *bold;
    const char *reset;
};

/*
 * No colors when standard output is not a terminal, when TERM is "dumb", or
 * when NO_COLOR is set. See https://no-color.org.
 */
enum color_mode term_color_mode(void);
struct colors term_colors(enum color_mode mode);

/* Columns of the terminal, or 0 when standard output is not a terminal. */
int term_columns(void);

/* Exit status for main(): reports output that could not be written. */
int finish_output(const char *program);

#endif
