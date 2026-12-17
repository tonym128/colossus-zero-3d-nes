# COLOSSUS ZERO 3D

A 9-boss NES game for the MMC5 mapper, in ca65 assembly, with a pre-rendered 3D overworld
you can rotate through 360 degrees.

**[Trailer, screenshots and download](https://tonym128.github.io/colossus-zero-3d-nes/)**

## Build

Needs `make`, `gcc` with OpenMP, [cc65](https://cc65.github.io/) (`ca65`, `ld65`) and
Python 3 with `numpy` and `Pillow`.

    make        # renders the art and builds colossus_zero_3d.nes
    make run    # plays it in RetroArch (Mesen core)
    make test   # plays through the game headlessly (Mesen libretro core)

The Mesen core is expected at `/usr/lib/libretro/mesen_libretro.so`.

## Credits

The pre-rendered 3D overworld was inspired by Benj Edwards' post on
[BX3D](https://www.bxfoundry.com/bx3d/), his 3D engine for the NES at BX Foundry. The code here is
our own; the idea of pre-rendering views into shared tiles for an MMC5 cartridge is his.

## Layout

- `src/` - 6502 assembly: engine, overworld, enemies, cinematics and one file per boss
- `tools/` - generators for the 3D views, sprites, 2D art and music (output goes to `gen/`)
- `tests/` - automated playthrough checks
- `docs/` - the game's website (GitHub Pages)
