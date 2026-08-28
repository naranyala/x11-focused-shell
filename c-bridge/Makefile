CC ?= cc
CFLAGS ?= -std=c11 -Wall -Wextra -Wpedantic -O2
PKG_CONFIG ?= pkg-config
PKGS = xcb xcb-ewmh xcb-icccm
TARGET = x11-focused-bridge
SOURCE = src/main.c

.PHONY: all check clean install

all: $(TARGET)

$(TARGET): $(SOURCE)
	$(CC) $(CFLAGS) $(SOURCE) $(shell $(PKG_CONFIG) --cflags --libs $(PKGS)) -o $@

check: $(TARGET)
	./$(TARGET) --help

install: $(TARGET)
	install -Dm755 $(TARGET) $(DESTDIR)$(HOME)/.local/bin/$(TARGET)

clean:
	rm -f $(TARGET)
