# SPDX-License-Identifier: ISC
prefix    ?= /usr/local
bindir    ?= $(prefix)/bin
datadir   ?= $(prefix)/share
mandir    ?= $(datadir)/man
pkgdatadir = $(datadir)/sector9
APPID      = io.github.troglobit.sector9
ICONS      = 16 22 24 32 48 64 128 256 512
ICO        = 16 24 32 48 64 256

PKG_CONFIG ?= pkg-config
SDL_CFLAGS := $(shell $(PKG_CONFIG) --cflags sdl2 SDL2_mixer)
SDL_LIBS   := $(shell $(PKG_CONFIG) --libs sdl2 SDL2_mixer)

CFLAGS ?= -O2 -g
CFLAGS += -std=gnu11 -Wall -Wextra $(SDL_CFLAGS)
LDLIBS += $(SDL_LIBS) -lm

OBJS    = src/main.o src/game.o src/gfx.o src/level.o src/sfx.o

all: sector9

sector9: $(OBJS)
	$(CC) $(LDFLAGS) -o $@ $^ $(LDLIBS)

$(OBJS): src/game.h

install: sector9
	install -D -m 755 sector9 $(DESTDIR)$(bindir)/sector9
	install -d $(DESTDIR)$(pkgdatadir)/music $(DESTDIR)$(pkgdatadir)/voice
	install -m 644 music/*.mod $(DESTDIR)$(pkgdatadir)/music/
	install -m 644 voice/*.wav $(DESTDIR)$(pkgdatadir)/voice/
	install -D -m 644 data/sector9.desktop $(DESTDIR)$(datadir)/applications/sector9.desktop
	install -D -m 644 data/$(APPID).metainfo.xml $(DESTDIR)$(datadir)/metainfo/$(APPID).metainfo.xml
	for n in $(ICONS); do \
		install -D -m 644 data/icons/sector9-$$n.png \
			$(DESTDIR)$(datadir)/icons/hicolor/$${n}x$$n/apps/sector9.png || exit 1; \
	done
	install -D -m 644 sector9.6 $(DESTDIR)$(mandir)/man6/sector9.6

uninstall:
	$(RM) $(DESTDIR)$(bindir)/sector9 $(DESTDIR)$(mandir)/man6/sector9.6
	$(RM) -r $(DESTDIR)$(pkgdatadir)
	$(RM) $(DESTDIR)$(datadir)/applications/sector9.desktop
	$(RM) $(DESTDIR)$(datadir)/metainfo/$(APPID).metainfo.xml
	$(RM) $(foreach n,$(ICONS),$(DESTDIR)$(datadir)/icons/hicolor/$(n)x$(n)/apps/sector9.png)

# The .deb lands in the parent directory, as dpkg-buildpackage does
deb:
	dpkg-buildpackage -b -us -uc

appimage:
	tools/appimage.sh

# Cross-built with mingw-w64, see tools/windows.sh
windows:
	tools/windows.sh

# The icons in data/icons are checked in.  This draws them again with the
# game's own --icon hook; it needs ImageMagick for the PNGs and for the
# .ico that the Windows build puts in sector9.exe.
icons: sector9
	set -e; for n in $(ICONS); do \
		./sector9 --icon $$n --shot data/icons/sector9-$$n.bmp; \
		convert data/icons/sector9-$$n.bmp -strip data/icons/sector9-$$n.png; \
		$(RM) data/icons/sector9-$$n.bmp; \
	done
	convert $(foreach n,$(ICO),data/icons/sector9-$(n).png) data/icons/sector9.ico

clean:
	$(RM) sector9 $(OBJS) tools/vocoder

# The spoken names in voice/ are checked in.  This makes them again with
# Piper and SoX, see tools/voice.sh.  VOICE is a Piper voice model; the ones
# here were made with en_US-joe-medium, which is CC0.  Piper adds a little
# randomness, so no two runs give the same files.
VOICE  ?= en_US-joe-medium.onnx
WORDS   = tower gun-tower crawler drone dart rover gunship heavy-tank \
	  warden pinwheel trident ram brood cyclone lancer swarm overseer \
	  sector-one sector-two sector-three sector-four sector-five \
	  sector-six sector-seven sector-eight sector-nine beyond

tools/vocoder: tools/vocoder.c
	$(CC) -O2 -Wall -Wextra -o $@ $< -lm

voices: tools/vocoder
	mkdir -p voice
	set -e; for w in $(WORDS); do tools/voice.sh $(VOICE) $$w; done

.PHONY: all install uninstall deb appimage windows icons clean voices
