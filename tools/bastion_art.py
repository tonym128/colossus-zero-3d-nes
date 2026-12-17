#!/usr/bin/env python3
"""COLOSSUS ZERO - Boss 8 IRON BASTION art: Archon Kraal's throne hall, war-mech and ordnance.

build_full_assets.py turns this into two 1 KB CHR pages of background ($80..$FF), two of
sprites ($40..$BF) and gen/bastion_tables.inc (nametable, tile ids, sprite layouts).
"""
import math
import random
from PIL import Image, ImageDraw
from tools.manga_art import quantize_panel, rle_encode
from tools.starduel_art import fmt, pat, quarter, to_tiles

SS = 8
BG_BASE, SPR_BASE = 0x80, 0x40

# Geometry shared with boss8_bastion.s
GEN_X, GEN_Y = (48, 192), 64            # shield generators, 16x24
DECK_Y, FLOOR_Y = 152, 200
DECKS = ((32, 96), (160, 224))

PALS = [
    [0x0F, 0x00, 0x10, 0x30],           # HUD, steel deck
    [0x0F, 0x07, 0x17, 0x10],           # hall: iron and rust
    [0x0F, 0x06, 0x16, 0x27],           # furnace, molten river, banners
    [0x0F, 0x0C, 0x2C, 0x30],           # live shield generator
]


# ---------------------------------------------------------------- sprites
def render(w, h, shapes):
    """Paint (colour, polygon | ('o', x, y, rx, ry)) shapes supersampled, then pick a colour per pixel."""
    img = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(img)
    for col, sh in shapes:
        if sh[0] == 'o':
            _, x, y, rx, ry = sh
            d.ellipse([v * SS for v in (x - rx, y - ry, x + rx, y + ry)], fill=col)
        else:
            d.polygon([(x * SS, y * SS) for x, y in sh], fill=col)
    px = img.load()
    out = []
    for y in range(h):
        row = []
        for x in range(w):
            n = [0] * 4
            for j in range(SS):
                for i in range(SS):
                    n[px[x * SS + i, y * SS + j]] += 1
            row.append(0 if n[0] > SS * SS * .55 else max((1, 2, 3), key=lambda c: n[c] * (1, 1.1, 1.3)[c - 1]))
        out.append(row)
    return out


def box(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


# Left half of the mech: 24x40, the centre line is x = 24
HORN = [(17, 13), (11, 9), (8, 0), (13, 5), (20, 8)]
SHOULDER = [(1, 14), (5, 8), (13, 8), (17, 13), (16, 21), (3, 21)]
TORSO = [(13, 12), (24, 8), (24, 34), (18, 32), (14, 24)]
HEAD = [(18, 6), (24, 4), (24, 17), (20, 15), (17, 11)]


def kraal_shapes(frame):
    s = [(2, HORN), (3, [(9, 2), (12, 6.5), (16, 8.5), (11, 8)])]
    if frame < 2:                        # shoulder cannon
        s += [(1, box(2, 18, 11, 37)), (2, box(3, 18, 5.5, 36)), (3, box(1, 33, 12, 35)),
              (2, box(1, 25, 12, 27))]
        s += [(3, box(3, 36, 10, 40))] if frame else [(1, box(3, 36, 10, 38))]
    else:                                # torn off: stump and cables
        s += [(1, box(5, 18, 11, 24)), (2, [(5, 24), (7, 24), (6, 30), (4, 28)]), (3, [(9, 23), (10.5, 23), (11, 29), (9.5, 27)])]
    s += [(1, SHOULDER), (2, [(2, 14), (5.5, 9), (13, 9), (16, 13), (15, 15), (3, 16)]),
          (3, [(5, 9), (12.6, 9), (13.4, 10.4), (4.4, 10.4)]), (3, ('o', 5.5, 18.4, 1, 1)), (3, ('o', 13, 18.4, 1, 1))]
    s += [(1, TORSO), (2, [(15, 14), (24, 11), (24, 20), (17, 22)]),
          (2, [(17, 24), (24, 23), (24, 25), (17.6, 26)]), (2, [(18, 28), (24, 27), (24, 29), (18.6, 30)])]
    s += [(1, ('o', 24, 26, 5.2, 5.2)), (3, ('o', 24, 26, 3.6, 3.6)), (2, ('o', 24, 26, 1.6, 1.6))]
    if frame == 2:                       # cracked chest plate
        s += [(3, [(15, 15), (17, 15), (19, 20), (17.5, 21)]), (0, [(18, 21), (20, 20), (20, 24), (18.5, 25)])]
    s += [(1, HEAD), (2, [(19.4, 6.6), (24, 5), (24, 9.4), (19, 9)]), (3, [(18.2, 10), (24, 11.6), (24, 14.4), (19.6, 13)])]
    # hover skirt
    s += [(1, [(16, 32), (24, 33), (24, 38), (19, 37)]), (2, [(18, 33.4), (24, 34.4), (24, 36), (19, 35)])]
    return s


def kraal(frame):
    return render(24, 40, kraal_shapes(frame))


def aegis():
    """Left half of Aegis seen from the front, 16x32, centre line x = 16."""
    return render(16, 32, [
        (1, box(8, 19, 13.4, 30)), (2, box(9, 20, 12, 28)), (3, box(6.6, 28, 14, 30.6)),
        (1, box(1, 8, 6, 24)), (2, box(2, 9, 5, 17)), (3, box(1, 20, 6, 22)), (2, box(2, 22, 5, 26)),
        (1, [(0, 6), (4, 2), (10, 4), (10, 12), (0, 12)]), (2, [(1, 6), (4, 3), (9, 5), (9, 8), (1, 8)]), (3, [(4, 3), (9, 4.6), (9, 6), (3, 5)]),
        (1, [(8, 6), (16, 5), (16, 22), (10, 20)]), (2, [(9, 8), (16, 7), (16, 14), (11, 14)]), (3, ('o', 16, 11, 3, 3)),
        (2, box(11, 16, 16, 18)), (1, [(11, 1), (16, 0), (16, 7), (11, 6)]), (3, box(12, 3, 16, 5)),
    ])


def build_sprites():
    tiles, ids = [], {}

    def add(name, ts):
        ids[name] = SPR_BASE + len(tiles)
        tiles.extend(ts)

    half = []                            # per-frame tile table, 3x5; transparent tiles -> 0
    for f in range(3):
        ids[f"KT_F{f}"] = len(half)
        for t in to_tiles(kraal(f)):
            if t == bytes(16):
                half.append(0)
            elif t in tiles:
                half.append(SPR_BASE + tiles.index(t))
            else:
                half.append(SPR_BASE + len(tiles))
                tiles.append(t)
    ag = []
    for t in to_tiles(aegis()):
        ag.append(0 if t == bytes(16) else SPR_BASE + len(tiles))
        if t != bytes(16):
            tiles.append(t)

    add("KS_SHELL", pat(["..1111..", ".122221.", ".122321.", ".122321.", ".122221.", "..1221..", "..3333..", "...33..."]) +
                    pat(["..1111..", ".122221.", ".122321.", ".122321.", ".122221.", "..1221..", "...33...", "..3..3.."]))
    add("KS_ORB", pat(["..1111..", ".122221.", "12233221", "12333321", "12333321", "12233221", ".122221.", "..1111.."]) +
                  pat(["........", "..1111..", ".122221.", ".123321.", ".123321.", ".122221.", "..1111..", "........"]))
    add("KS_BOLT", pat(["...33...", "..3333..", "..3333..", "..2332..", "..2332..", "..2222..", "...22...", "...11..."]))
    add("KS_FLAME", pat([".233332.", ".233332.", "..2332..", "..2332..", "...33...", "...22...", "........", "........"]) +
                    pat([".233332.", "..2332..", "...32...", "...22...", "........", "........", "........", "........"]))
    add("KS_WARD", pat(["...33...", "..3..3..", ".3.22.3.", "3.2332.3", "3.2332.3", ".3.22.3.", "..3..3..", "...33..."]) +
                   pat(["........", "...22...", "..2..2..", ".2.33.2.", ".2.33.2.", "..2..2..", "...22...", "........"]))
    add("KS_BEAM", pat(["333333..", ".333333.", "..333333", ".222222.", "222222..", "........", "........", "........"]))
    rnd = random.Random(8)
    n1 = [[rnd.random() for _ in range(8)] for _ in range(8)]

    def boom(r_out, r_in, hot, keep):
        def f(dx, dy):
            r = math.hypot(dx, dy) + (n1[int(dy + 7.5)][int(dx + 7.5)] - 0.5) * 2.2
            if r > r_out or r < r_in or n1[int(dx + 7.5)][int(dy + 7.5)] > keep:
                return 0
            return 3 if r < hot else 2 if r < hot + 2.4 else 1
        return quarter(f)
    add("KS_BOOM", [boom(4.6, 0, 4, 1), boom(8.2, 0, 4.2, 1), boom(9.4, 3.2, 4.4, .8), boom(10.4, 6, 5, .5)])
    assert len(tiles) <= 128, len(tiles)
    return b"".join(tiles), ids, half, ag


# ---------------------------------------------------------------- throne hall
def build_hall():
    W, H = 256, 240
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    attr = [[1] * 16 for _ in range(15)]

    def paint(x0, y0, x1, y1, pal):
        for by in range(y0 // 16, (y1 + 15) // 16):
            for bx in range(x0 // 16, (x1 + 15) // 16):
                attr[by][bx] = pal

    # Back wall: riveted plates, kept dark so the fight reads on top of it
    for y in range(32, FLOOR_Y, 32):
        d.line((0, y, W, y), fill=1)
        for x in range(0, W, 32):
            x0 = x + (16 if (y // 32) & 1 else 0)
            d.line((x0, y, x0, y + 31), fill=1)
            for rx, ry in ((3, 3), (28, 3)):
                d.point((x0 + rx, y + ry), fill=2)

    # Ceiling girder with lattice
    d.rectangle((0, 32, W, 47), fill=0)
    d.rectangle((0, 32, W, 34), fill=2)
    d.rectangle((0, 45, W, 47), fill=1)
    d.line((0, 44, W, 44), fill=2)
    for x in range(0, W, 16):
        d.line((x, 44, x + 8, 35), fill=1, width=2)
        d.line((x + 8, 35, x + 16, 44), fill=1, width=2)

    # Great furnace behind the throne: tall barred arch, glowing from below
    d.rectangle((96, 80, 159, 191), fill=0)
    d.pieslice((96, 48, 159, 111), 180, 360, fill=0)
    for y in range(60, 192):
        for x in range(100, 156):
            if (x - 127.5) ** 2 + (y - 80) ** 2 > 27.5 ** 2 and y < 80:
                continue
            heat = (y - 104) / 88
            th = ([0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5][(y & 3) * 4 + (x & 3)] + .5) / 16
            img.putpixel((x, y), 0 if heat < th * .6 else 1 if heat < .35 + th * .5 else 2)
    for x in (107, 117, 127, 137, 147):
        d.rectangle((x, 56, x + 1, 191), fill=0)
    d.arc((96, 48, 159, 111), 180, 360, fill=2, width=3)
    d.rectangle((96, 80, 98, 191), fill=2)
    d.rectangle((157, 80, 159, 191), fill=2)
    paint(96, 48, 160, 192, 2)

    # Columns
    for x in (0, 240):
        d.rectangle((x, 48, x + 15, FLOOR_Y), fill=0)
        d.rectangle((x + 2, 48, x + 13, FLOOR_Y), fill=1)
        d.rectangle((x + 3, 48, x + 5, FLOOR_Y), fill=2)
        for y in (48, 112, 176):
            d.rectangle((x, y, x + 15, y + 7), fill=2)
            d.line((x, y, x + 15, y), fill=3)

    # War banners with Kraal's horned skull
    for x in (80, 160):
        d.rectangle((x, 48, x + 15, 79), fill=1)
        d.polygon([(x, 80), (x + 15, 80), (x + 15, 94), (x + 7.5, 87), (x, 94)], fill=1)
        d.line((x, 48, x + 15, 48), fill=3)
        d.polygon([(x + 2, 56), (x + 4, 62), (x + 11, 62), (x + 13, 56), (x + 13, 66), (x + 10, 72), (x + 5, 72), (x + 2, 66)], fill=3)
        d.rectangle((x + 4, 65, x + 6, 67), fill=1)
        d.rectangle((x + 9, 65, x + 11, 67), fill=1)
        paint(x, 48, x + 16, 96, 2)

    # Shield generators: caged coil hanging on a conduit
    for x in GEN_X:
        d.rectangle((x - 1, 48, x + 16, 95), fill=0)
        d.rectangle((x + 6, 48, x + 9, 64), fill=2)
        d.rectangle((x, GEN_Y, x + 15, GEN_Y + 23), fill=1)
        d.rectangle((x, GEN_Y, x + 15, GEN_Y + 2), fill=3)
        d.rectangle((x, GEN_Y + 21, x + 15, GEN_Y + 23), fill=3)
        d.ellipse((x + 2, GEN_Y + 4, x + 13, GEN_Y + 19), fill=2)
        d.ellipse((x + 5, GEN_Y + 7, x + 10, GEN_Y + 16), fill=3)
        paint(x, 48, x + 16, 96, 3)

    # Gantries on lattice legs
    for x0, x1 in DECKS:
        for x in (x0 + 8, x1 - 16):
            d.rectangle((x, DECK_Y + 8, x + 7, FLOOR_Y), fill=0)
            d.line((x, DECK_Y + 8, x, FLOOR_Y), fill=2)
            d.line((x + 7, DECK_Y + 8, x + 7, FLOOR_Y), fill=2)
            for y in range(DECK_Y, FLOOR_Y, 8):
                d.line((x, y, x + 7, y + 7), fill=1)
        d.rectangle((x0, DECK_Y, x1 - 1, DECK_Y + 7), fill=1)
        d.line((x0, DECK_Y, x1 - 1, DECK_Y), fill=3)
        d.line((x0, DECK_Y + 1, x1 - 1, DECK_Y + 1), fill=3)
        for x in range(x0, x1, 8):
            d.polygon([(x + 1, DECK_Y + 7), (x + 4, DECK_Y + 3), (x + 6, DECK_Y + 7)], fill=0)

    # Main deck: steel lip over shadow, then the molten river
    d.rectangle((0, 192, W, H), fill=0)
    d.rectangle((0, 192, W, 193), fill=1)
    for x in range(0, W, 16):
        d.line((x, 194, x, 199), fill=1)
    d.rectangle((0, FLOOR_Y, W, FLOOR_Y + 1), fill=3)
    d.rectangle((0, FLOOR_Y + 2, W, FLOOR_Y + 7), fill=1)
    for x in range(0, W, 8):
        d.polygon([(x, FLOOR_Y + 6), (x + 3, FLOOR_Y + 6), (x + 6, FLOOR_Y + 3), (x + 3, FLOOR_Y + 3)], fill=2)
    paint(0, 208, 256, 240, 2)
    paint(0, 192, 256, 208, 0)
    for y in range(FLOOR_Y + 10, H):
        for x in range(W):
            t = y - (FLOOR_Y + 14) + 1.6 * math.sin(x * math.tau / 32) + .8 * math.sin(x * math.tau / 16 + 1)
            img.putpixel((x, y), 0 if t < 0 else 3 if t < 1.6 else 2 if t < 6 or (x * 3 + y * 5) % 16 < 4 else 1)
    d.rectangle((0, 0, W, 31), fill=0)
    paint(0, 0, 256, 32, 0)

    q = quantize_panel(img, attr, PALS, tile_base=BG_BASE, max_tiles=128)
    nt = [list(q["nt"][r * 32:(r + 1) * 32]) for r in range(30)]
    for r in range(4):
        nt[r] = [0x20] * 32
    nt[3] = [0x02] * 32
    for c, ch in ((1, "KAEL:"), (16, "KRAAL:")):
        nt[1][c:c + len(ch)] = [ord(x) for x in ch]
    return q["chr"], bytes(b for r in nt for b in r) + bytes(q["attr"]), q["preview"], q["tile_count"]


def build_tables(ids, half, ag, nt):
    s = "; Generated by tools/bastion_art.py - do not edit\n"
    for k, v in ids.items():
        s += f"{k} = ${v:02X}\n"
    s += fmt("kb_half", half) + fmt("kb_aegis", ag) + fmt("kb_nt_rle", rle_encode(nt))
    # Attribute bytes that turn a dead generator to rust: left (2 rows), right (2 rows)
    at = nt[960:]
    dead = []
    for x in GEN_X:
        for ay in (1, 2):
            o, sh = ay * 8 + x // 32, (x // 16 & 1) * 2
            v = at[o]
            for q in (sh, sh + 4):
                if v >> q & 3 == 3:
                    v = v & ~(3 << q) | 1 << q
            dead += [0xC0 + o, v]
    s += fmt("kb_dead", dead)
    s += fmt("kb_pals", [c for p in PALS for c in p])
    return s


if __name__ == "__main__":
    pal = {0: (0, 0, 0), 1: (90, 10, 5), 2: (180, 50, 30), 3: (240, 160, 60)}
    pb = {0: (0, 0, 0), 1: (10, 40, 150), 2: (80, 160, 255), 3: (255, 255, 255)}
    im = Image.new("RGB", (240, 44), (30, 30, 40))
    for f in range(3):
        for y, r in enumerate(kraal(f)):
            for x, c in enumerate(r + r[::-1]):
                im.putpixel((f * 56 + x, y), pal[c])
    for y, r in enumerate(aegis()):
        for x, c in enumerate(r + r[::-1]):
            im.putpixel((180 + x, y), pb[c])
    im.resize((960, 176), 0).save("gen/previews/bastion_sprites.png")
    c, n, p, k = build_hall()
    p.resize((768, 720), 0).save("gen/previews/bastion_hall.png")
    print(k, "BG tiles", len(build_sprites()[0]) // 16, "sprite tiles", len(rle_encode(n)), "B nametable")
