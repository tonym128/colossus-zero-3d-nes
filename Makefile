# COLOSSUS ZERO 3D — Full 9-Boss + 9-Biome 3D NES MMC5 ROM
GAME ?= colossus_zero_3d
CA65 ?= ca65
LD65 ?= ld65
CC   ?= gcc
RETROARCH ?= retroarch
NES_CORE  ?= /usr/lib/libretro/mesen_libretro.so
EMCC ?= $(shell command -v emcc || echo /usr/lib/emscripten/emcc)

SRC := $(wildcard src/*.s src/*.inc)
GEN_3D := gen/bg_chr_q0.bin gen/bg_chr_q1.bin gen/bg_chr_q2.bin gen/bg_chr_q3.bin \
          gen/views_lz.bin gen/views_dir.inc gen/rooms_phys.bin
GEN_ASSETS := gen/chr_rom.bin gen/ow3d_tables.inc gen/sound_data.inc \
              gen/platform_chr.inc gen/manga_pack1.inc gen/manga_pack2.inc \
              gen/manga_pack3.inc gen/manga_pack4.inc gen/manga_pack5.inc \
              gen/manga_pack6.inc gen/starduel_nt.inc gen/starduel_tables.inc \
              gen/bastion_tables.inc gen/leviathan_tables.inc gen/chitin_tables.inc gen/solaris_tables.inc gen/victory.inc gen/victory_pages.inc

all: $(GAME).nes

$(GAME).nes: game.o mmc5.cfg
	$(LD65) -C mmc5.cfg -o $@ game.o -m game.map -Ln $(GAME).lbl --dbgfile game.dbg
	@ls -lh $@

game.o: $(SRC) $(GEN_3D) $(GEN_ASSETS)
	$(CA65) -g -I src -I . src/main.s -o $@

gen/render_9rooms: tools/render_9rooms.c
	@mkdir -p gen/previews
	$(CC) -O3 -fopenmp -Wall -Wextra $< -o $@ -lm

$(GEN_3D) &: gen/render_9rooms
	./gen/render_9rooms

$(GEN_ASSETS) &: $(wildcard tools/*.py) $(GEN_3D)
	python3 tools/build_full_assets.py

test: $(GAME).nes
	python3 tests/verify_full_game.py $(GAME).nes

run: $(GAME).nes
	$(RETROARCH) -L $(NES_CORE) $<

# The website's built-in emulator (emu/README.md) and the ROM it plays
EMU_SRC := emu/emu.c emu/apu.cpp emu/NesApu.cpp $(wildcard emu/*.h) emu/agnes.c
EMU_EXPORTS := _emu_rom,_emu_start,_emu_frame,_emu_pixels,_emu_audio,_emu_pcm

site: docs/play/emu.js $(GAME).nes
	cp $(GAME).nes docs/play/$(GAME).nes

docs/play/emu.js: $(EMU_SRC)
	$(EMCC) -O3 -Wall -Iemu emu/emu.c emu/apu.cpp emu/NesApu.cpp -o $@ \
	    -sMODULARIZE -sEXPORT_NAME=NesEmu -sENVIRONMENT=web -sFILESYSTEM=0 \
	    -sEXPORTED_FUNCTIONS=$(EMU_EXPORTS) -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16

clean:
	rm -rf game.o game.map game.dbg $(GAME).nes $(GAME).lbl gen tests/shots

.PHONY: all test run site clean
