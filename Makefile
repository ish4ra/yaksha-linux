# Yaksha Linux: native system tools
#
#   make                        Build yaksha-fetch and yaksha-ctl in build/bin/
#   make install DESTDIR=<dir>  Install them in <dir>/usr/local/bin/
#   make clean                  Remove only what this Makefile built
#
# The image build compiles these inside the Debian root filesystem, so that
# they match its C library. See scripts/02-build-rootfs.sh.

CC      ?= cc
CFLAGS  ?= -O2
PREFIX  ?= /usr/local
DESTDIR ?=

TOOLS   := yaksha-fetch yaksha-ctl
BIN_DIR := build/bin
OBJ_DIR := build/obj

# Kept apart from CFLAGS, so that overriding CFLAGS does not drop them.
WARNINGS := -std=c11 -Wall -Wextra -Werror
INCLUDES := -D_POSIX_C_SOURCE=200809L -Isrc/common -I$(OBJ_DIR)

COMMON   := $(patsubst src/%.c,$(OBJ_DIR)/%.o,$(wildcard src/common/*.c))
BINARIES := $(TOOLS:%=$(BIN_DIR)/%)

.PHONY: all install clean

all: $(BINARIES)

$(BIN_DIR)/%: $(OBJ_DIR)/%/main.o $(COMMON)
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $^

$(OBJ_DIR)/%.o: src/%.c Makefile
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(INCLUDES) $(WARNINGS) $(CFLAGS) -MMD -MP -c -o $@ $<

# The mask, as one C string for each line.
$(OBJ_DIR)/emblem.inc: branding/ascii/yaksha-ascii.txt Makefile
	@mkdir -p $(@D)
	sed -e 's/[\\"]/\\&/g' -e 's/^/"/' -e 's/$$/",/' $< > $@.tmp
	@mv $@.tmp $@

$(OBJ_DIR)/yaksha-fetch/main.o: $(OBJ_DIR)/emblem.inc

install: all
	install -d $(DESTDIR)$(PREFIX)/bin
	install -m 0755 $(BINARIES) $(DESTDIR)$(PREFIX)/bin/

# build/ also holds the kernel, root filesystem and ISO. Leave those alone.
clean:
	rm -rf $(BIN_DIR) $(OBJ_DIR)

.SECONDARY:
-include $(wildcard $(OBJ_DIR)/*/*.d)
