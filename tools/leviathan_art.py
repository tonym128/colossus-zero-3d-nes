#!/usr/bin/env python3
"""COLOSSUS ZERO - Boss 7 LEVIATHAN-07 art: its back at sea, its belly, and its heart.

Each stage has two 1 KB background pages ($80..$FF); the heart's page exists twice so the
engine can make it beat by switching banks. Sprites share one or two pages ($40..$BF).
"""
import math
import random
from PIL import Image, ImageDraw
from tools.bastion_art import box, render
from tools.manga_art import encode_nes_tile, quantize_panel, rle_encode
from tools.starduel_art import fmt, pat, quarter, to_tiles

BG_BASE, SPR_BASE = 0x80, 0x40
FLOOR_Y = 200

# Geometry shared with boss7_leviathan.s
FIN_X = (32, 112, 192)                  # 32 px wide fins; the 16x16 lock sits at +8, y 176
LOCK_Y = 176
PLATS = [[], [(24, 88, 152), (168, 232, 152), (96, 160, 120)], [(16, 72, 152), (184, 240, 152)]]
HEART = (96, 48)                        # 64x64

PALS = [
    [[0x0F, 0x00, 0x10, 0x30], [0x0F, 0x0C, 0x01, 0x31], [0x0F, 0x0C, 0x1C, 0x27], [0x0F, 0x01, 0x10, 0x30]],
    [[0x0F, 0x00, 0x10, 0x30], [0x0F, 0x05, 0x06, 0x16], [0x0F, 0x05, 0x0A, 0x2A], [0x0F, 0x07, 0x00, 0x10]],
    [[0x0F, 0x00, 0x10, 0x30], [0x0F, 0x05, 0x06, 0x16], [0x0F, 0x06, 0x16, 0x36], [0x0F, 0x07, 0x00, 0x10]],
]
BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


def dith(x, y):
    return (BAYER[(y & 3) * 4 + (x & 3)] + .5) / 16


# ---------------------------------------------------------------- sprites
def head_shapes(jaw):
    """Left half (24x40, centre line x = 24) of the armoured sea-serpent, seen head on."""
    j = 7 if jaw else 0
    s = [(1, [(11, 9), (0, 0), (2, 12), (0, 17), (9, 20)]), (2, [(10, 10), (2, 3), (4, 12), (9, 16)])]   # fin
    s += [(1, [(11, 22 + j), (24, 25 + j), (24, 33 + j), (19, 32.6 + j), (13, 28 + j)]),                 # lower jaw
          (2, [(14, 26 + j), (24, 29 + j), (24, 31 + j), (19, 30.6 + j)])]
    if jaw:
        s += [(0, [(12, 22), (24, 22), (24, 32), (14, 30)])]
    for x in (14.4, 18.6, 22.6):
        s += [(3, [(x - 1.7, 26.4 + j), (x, 20.6 + j), (x + 1.7, 27 + j)])]
    s += [(1, [(24, 3), (17, 5), (10, 10), (7, 17), (10, 24), (24, 26)]),                                # skull
          (2, [(24, 5), (18, 7), (12, 11), (17, 13), (24, 17)]),
          (2, [(14.5, 21), (19, 18), (24, 18), (24, 24), (12, 23.4)]),
          (1, ('o', 20.6, 21, 1.1, .8))]
    for x in (12.6, 17, 21.6):                                                                          # fangs
        s += [(3, [(x - 1.8, 23.4), (x, 30), (x + 1.8, 23.4)])]
    s += [(1, [(24, 0), (20.6, 0), (19, 13), (24, 17)]), (2, [(24, 0), (22.4, 1), (21.6, 11), (24, 14)])]  # crest
    s += [(3, [(9.6, 13.4), (18.6, 17.4), (17, 19.4), (11.4, 18.4)]), (1, box(14, 14.8, 15.6, 19.4))]    # slit eye
    return s


def build_sprites():
    tiles, ids = [], {}

    def add(name, ts):
        ids[name] = SPR_BASE + len(tiles)
        tiles.extend(ts)

    head = []
    for f in range(2):
        ids[f"LH_F{f}"] = len(head)
        for t in to_tiles(render(24, 40, head_shapes(f))):
            if t == bytes(16):
                head.append(0)
            elif t in tiles:
                head.append(SPR_BASE + tiles.index(t))
            else:
                head.append(SPR_BASE + len(tiles))
                tiles.append(t)

    # Everything below is a quarter (or half) mirrored by the engine
    add("LS_NECK", [quarter(lambda dx, dy: 0 if math.hypot(dx, dy) > 7.6 else 1 if math.hypot(dx, dy) > 5.6 or abs(dy) < 1 else 2
                            if math.hypot(dx, dy) > 2.6 else 3)])

    def blades(off):
        """Top-left 16x16 of a four-way symmetric 32x32 turbine."""
        g = []
        for y in range(16):
            row = []
            for x in range(16):
                dx, dy = x - 15.5, y - 15.5
                r, a = math.hypot(dx, dy), math.degrees(math.atan2(-dy, -dx))
                if r > 15.6:
                    c = 0
                elif r > 13.2:
                    c = 2 if r < 14.6 else 1
                elif r < 4.4:
                    c = 3 if r < 2.6 else 1
                else:
                    c = 2 if min(abs((a - off) % 45 - 22.5), 99) < 9 else 1 if min(abs((a - off) % 45 - 22.5), 99) < 14 else 0
                row.append(c)
            g.append(row)
        return to_tiles(g)
    add("LS_TURB", blades(0) + blades(22.5))

    def cell(r0, spike):
        def f(dx, dy):
            r, a = math.hypot(dx, dy), math.atan2(dy, dx)
            lim = r0 + spike * math.cos(a * 8)
            return 0 if r > lim else 1 if r > lim - 1.6 else 2 if r > 2.6 else 3
        return quarter(f)
    add("LS_CELL", [cell(6.2, 1.4), cell(6.2, -1.4)])
    add("LS_ORB", pat(["..1111..", ".122221.", "12233221", "12333321", "12333321", "12233221", ".122221.", "..1111.."]) +
                  pat(["........", "..1111..", ".122221.", ".123321.", ".123321.", ".122221.", "..1111..", "........"]))
    add("LS_BOLT", pat(["...33...", "..3333..", "..3333..", "..2332..", "..2332..", "..2222..", "...22...", "...11..."]) +
                   pat(["........", "........", "..222333", "12222333", "12222333", "..222333", "........", "........"]))
    add("LS_WAVE", to_tiles([[int(c) if c != '.' else 0 for c in r] for r in [
        "......333.......", "....3322233.....", "...32211122.....", "..322111.12.....",
        "..32111...1.....", ".322111.........", ".32211..........", ".322111.........",
        "3222111.........", "32221111........", "322221111.......", "3222221111......",
        "32222222111111..", "3222222222111111", "3222222222222111", "2222222222222222"]]))
    rnd = random.Random(8)
    n1 = [[rnd.random() for _ in range(8)] for _ in range(8)]

    def boom(r_out, r_in, hot, keep):
        def f(dx, dy):
            r = math.hypot(dx, dy) + (n1[int(dy + 7.5)][int(dx + 7.5)] - 0.5) * 2.2
            if r > r_out or r < r_in or n1[int(dx + 7.5)][int(dy + 7.5)] > keep:
                return 0
            return 3 if r < hot else 2 if r < hot + 2.4 else 1
        return quarter(f)
    add("LS_BOOM", [boom(4.6, 0, 4, 1), boom(8.2, 0, 4.2, 1), boom(9.4, 3.2, 4.4, .8), boom(10.4, 6, 5, .5)])
    add("LS_BUB", pat(["........", "...22...", "..2..2..", ".2.3..2.", ".2....2.", "..2..2..", "...22...", "........"]))
    assert len(tiles) <= 128, len(tiles)
    return b"".join(tiles), ids, head


# ---------------------------------------------------------------- stages
def canvas():
    img = Image.new("L", (256, 240), 0)
    attr = [[1] * 16 for _ in range(15)]

    def paint(x0, y0, x1, y1, pal):
        for by in range(y0 // 16, (y1 + 15) // 16):
            for bx in range(x0 // 16, (x1 + 15) // 16):
                attr[by][bx] = pal
    paint(0, 0, 256, 32, 0)
    return img, ImageDraw.Draw(img), attr, paint


LOCKS = {                                                  # 16x16: shut, open, broken
    "shut":   ["1111111111111111", "1222222222222221", "1211111111111121", "1212222222222121"] + ["1212222112222121"] * 2 +
              ["1212221111222121"] * 4 + ["1212222112222121"] * 2 + ["1212222222222121", "1211111111111121", "1222222222222221", "1111111111111111"],
    "open":   ["1111111111111111", "1222222222222221", "1211333333331121", "1213333333333121", "1233331111333321", "1233311111133321",
               "1333113333113331", "1333113333113331", "1333113333113331", "1333113333113331", "1233311111133321", "1233331111333321",
               "1213333333333121", "1211333333331121", "1222222222222221", "1111111111111111"],
    "broken": ["1.11..1111..1.11", "122.1.12211.1221", "1.1...1..1...121", "1......1......21", "11....1.1....111", ".1..1.....1...1.",
               "1......1.......1", "12...1...1....21", "121.........1.21", "1......1.......1", ".1..1.....1...1.", "11.....1.....111",
               "1.1..1...1..1.21", "12111.1.1.111121", "1222211121122221", "1111111111111111"],
}


def grid(rows):
    return [[0 if c == '.' else int(c) for c in r] for r in rows]


def blit(img, g, x0, y0):
    for y, r in enumerate(g):
        for x, c in enumerate(r):
            img.putpixel((x0 + x, y0 + y), c)


def stage_back():
    """Night sea. Kael stands on the armoured spine between three dorsal fins."""
    img, d, attr, paint = canvas()
    # Moon (palette 3) and ragged cloud bands
    d.ellipse((200, 40, 231, 71), fill=2)
    d.ellipse((203, 41, 231, 69), fill=3)
    for x, y, r in ((212, 50, 3), (221, 60, 4), (212, 62, 1)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=2)
    paint(192, 32, 240, 80, 3)
    for y0, x0, x1 in ((56, 0, 128), (80, 64, 192), (96, 0, 64), (96, 176, 256)):
        for x in range(x0, x1):
            h = 4 + 3 * math.sin(x * math.tau / 32) + 2 * math.sin(x * math.tau / 16 + 1)
            e = min(1, (x - x0) / 8, (x1 - x) / 8)
            for y in range(int(y0 - h * e), int(y0 + 3 * e)):
                if y > y0 - h * e + 1.5 or x & 1:
                    img.putpixel((x, y), 1)
    for x, y in ((24, 66), (88, 44), (150, 50), (136, 100), (40, 106), (170, 62), (12, 82), (104, 84), (248, 104)):
        img.putpixel((x, y), 3)
    # Open sea, moonlit under the moon
    for y in range(120, FLOOR_Y):
        for x in range(256):
            row = y // 8 & 1
            w = math.sin((x + 8 * row) * math.tau / 16) + .4 * math.sin(x * math.tau / 8)
            band = (y - 120) % 8
            c = 2 if y < 122 else 0
            if y >= 122:
                if band == int(2.5 + 1.4 * w):
                    c = 3 if 224 <= x < 240 else 2
                elif band > 4 + 1.5 * w and (x + y) & 1:
                    c = 1
            img.putpixel((x, y), c)
    # Dorsal fins: swept blades with ribs, a lock clamped on the root
    for fx in FIN_X:
        d.rectangle((fx, 112, fx + 31, 119), fill=0)
        d.polygon([(fx + 1, 199), (fx + 4, 160), (fx + 16, 128), (fx + 30, 112), (fx + 27, 150), (fx + 31, 199)], fill=1)
        for k in range(4):
            d.line((fx + 6 + k * 6, 176, fx + 15 + k * 4, 134 - k * 5), fill=2)
        d.line([(fx + 1, 199), (fx + 4, 160), (fx + 16, 128), (fx + 30, 112)], fill=2, width=2)
        paint(fx, 112, fx + 32, 208, 2)
        blit(img, grid(LOCKS["shut"]), fx + 8, LOCK_Y)
    # The back: overlapping armour scutes
    d.rectangle((0, FLOOR_Y, 256, 240), fill=1)
    paint(0, 192, 256, 240, 2)
    for x in range(0, 256, 32):
        for r, (y0, off) in enumerate(((FLOOR_Y, 0), (FLOOR_Y + 14, 16), (FLOOR_Y + 28, 0))):
            xx = (x + off) % 256
            for q in (xx, xx - 256):
                d.pieslice((q, y0 - 16, q + 31, y0 + 14), 0, 180, fill=1 if r & 1 else 1, outline=2)
                d.line((q + 8, y0 + 6, q + 23, y0 + 6), fill=2)
                d.point((q + 15, y0 + 10), fill=3)
    d.rectangle((0, FLOOR_Y, 256, FLOOR_Y + 1), fill=2)
    d.line((0, FLOOR_Y + 3, 256, FLOOR_Y + 3), fill=0)
    return img, attr


def flesh(img, d, seed):
    """Wet folded walls: ridges that bulge in from the sides and ceiling."""
    for y in range(32, 240):
        for x in range(256):
            side = min(x, 255 - x)
            edge = 15 + 5 * math.sin(y * math.tau / 32 + (0 if x < 128 else 2)) + max(0, 60 - y) ** 1.25 * .35
            fold = math.sin(side * .5 + 2.2 * math.sin(y * math.tau / 32))
            if side < edge:
                c = 3 if edge - side < 1.6 else 2 if fold > .1 else 1
            else:
                c = 0
            img.putpixel((x, y), c)
    for x in range(256):                                   # dripping ceiling
        h = 42 + 5 * math.sin(x * math.tau / 32 + seed) + 4 * max(0, math.sin(x * math.tau / 16 + 1)) ** 4
        for y in range(32, int(h)):
            img.putpixel((x, y), 3 if y > h - 2.2 else 2 if (y + x // 3) % 7 < 3 else 1)


def wreck(d, paint, plats):
    """Platforms: torn ship plating."""
    for x0, x1, y in plats:
        d.rectangle((x0, y, x1 - 1, y + 7), fill=2)
        d.rectangle((x0, y, x1 - 1, y + 1), fill=3)
        d.line((x0, y + 7, x1 - 1, y + 7), fill=1)
        for x in range(x0 + 4, x1, 8):
            d.point((x, y + 4), fill=1)
        d.polygon([(x0, y + 8), (x0, y + 4), (x0 + 5, y + 8)], fill=0)
        d.polygon([(x1 - 1, y + 8), (x1 - 1, y + 3), (x1 - 6, y + 8)], fill=0)
        paint(x0, y & ~15, x1, (y & ~15) + 16, 3)


def stage_belly():
    img, d, attr, paint = canvas()
    flesh(img, d, 0)
    # Ribs arching behind the wreckage
    for k in range(3):
        x = 40 + k * 24
        for m in (0, 1):
            pts = [(x - 12, 150), (x - 8, 96), (x + 6, 62), (x + 22, 48)]
            if m:
                pts = [(255 - a, b) for a, b in pts]
            d.line(pts, fill=2, width=3)
            d.line([(a + (1 if not m else -1), b) for a, b in pts], fill=1)
    for x0, x1, y in PLATS[1]:
        d.rectangle((x0 & ~15, y & ~15, ((x1 + 15) & ~15) - 1, (y & ~15) + 15), fill=0)
    wreck(d, paint, PLATS[1])
    # Tide zone: palette 2 carries the acid, so only colours 1 and 2 appear while it is low
    paint(0, 160, 256, 240, 2)
    for y in range(160, 240):
        for x in range(256):
            side = min(x, 255 - x)
            edge = 13 + 4 * math.sin(y * math.tau / 32)
            img.putpixel((x, y), 1 if side < edge and (side + y // 3) % 5 < 3 else 0)
    d.rectangle((0, FLOOR_Y, 256, FLOOR_Y + 7), fill=1)
    for x in range(256):
        if math.sin(x * math.tau / 16) > 0:
            img.putpixel((x, FLOOR_Y + 5), 0)
    for y in range(FLOOR_Y + 8, 240):
        for x in range(256):
            t = y - (FLOOR_Y + 11) - 1.4 * math.sin(x * math.tau / 32)
            img.putpixel((x, y), 0 if t < 0 else 3 if t < 2 or (x * 5 + y * 3) % 32 == 0 else 2)
    return img, attr


def acid_px(x, y):
    t = y - 2.5 - 1.5 * math.sin(x * math.tau / 32)
    return 0 if t < 0 else 3 if t < 2 else 2


ACID_TOP = [[[acid_px(x + 8 * k, y) for x in range(8)] for y in range(8)] for k in range(4)]
ACID_BODY = [[3 if (x * 5 + y * 3) % 32 == 0 else 2 for x in range(8)] for y in range(8)]


def heart_grid(open_):
    """64x64 bio-mechanical heart; open = valves apart and the reactor showing."""
    k = 1.0 if open_ else .84
    s = [(1, ('o', 21, 26, 15 * k, 16 * k)), (1, ('o', 43, 26, 15 * k, 16 * k)),
         (1, [(32 - 26 * k, 30), (32 + 26 * k, 30), (32 + 12 * k, 48 * k + 5), (32, 60 * k + 2), (32 - 12 * k, 48 * k + 5)])]
    s += [(2, ('o', 21, 25, 12 * k, 13 * k)), (2, ('o', 43, 25, 12 * k, 13 * k)),
          (2, [(32 - 22 * k, 30), (32 + 22 * k, 30), (32 + 9 * k, 46 * k + 5), (32, 55 * k + 2), (32 - 9 * k, 46 * k + 5)])]
    s += [(3, ('o', 15, 18, 3 * k, 5 * k)), (1, box(18, 0, 25, 14)), (2, box(19.6, 0, 22, 13)), (1, box(38, 0, 46, 12)), (2, box(40, 0, 42.4, 11))]
    for pts in ([(8, 26), (16, 32), (14, 40), (22, 48)], [(56, 24), (48, 31), (51, 40), (42, 47)]):
        pts = [(32 + (x - 32) * k * k, 26 + (y - 26) * k) for x, y in pts]          # shrink with the heart
        for a, b in zip(pts, pts[1:]):
            s += [(1, [(a[0] - 1, a[1]), (a[0] + 1, a[1]), (b[0] + 1, b[1]), (b[0] - 1, b[1])])]
    r = 11 if open_ else 8
    s += [(1, ('o', 32, 33, r + 2, r + 2))]
    if open_:
        s += [(3, ('o', 32, 33, r, r)), (2, ('o', 32, 33, 6, 6)), (3, ('o', 32, 33, 3.4, 3.4))]
        s += [(1, box(31.2, 22, 32.8, 27)), (1, box(31.2, 39, 32.8, 44)), (1, box(21, 32.2, 26, 33.8)), (1, box(38, 32.2, 43, 33.8))]
    else:
        s += [(2, ('o', 32, 33, r, r)), (1, [(24, 32), (40, 32), (40, 34), (24, 34)]), (1, box(31, 25, 33, 41))]
    top = render(64, 64, s)
    return [[top[y][x] or (0, 1, 1, 2)[artery(HEART[0] + x, HEART[1] + y)] for x in range(64)] for y in range(64)]


def artery(x, y):
    """Colour of the two arteries that run from wall to wall behind the heart (16 px repeat)."""
    for yc in (68, 92):
        t = y - yc - 2 * math.sin(x * math.tau / 16)
        if abs(t) < 4 and abs(y - yc) < 8:
            return 3 if -2.6 < t < -1.4 else 2 if -3 < t < 2 else 1
    return 0


def stage_heart():
    img, d, attr, paint = canvas()
    flesh(img, d, 2)
    hx, hy = HEART
    # Arteries from the heart to the walls: one 16 px repeat
    for y in range(60, 101):
        for x in range(12, 244):
            if artery(x, y):
                img.putpixel((x, y), artery(x, y))
    d.rectangle((hx, 32, hx + 63, hy + 63), fill=0)
    for x, w, b in ((hx + 18, 7, 2), (hx + 38, 8, 2)):      # trunks into the ceiling, in line with the heart's
        d.rectangle((x, 32, x + w - 1, hy), fill=1)
        d.rectangle((x + b, 32, x + b + 1, hy), fill=2)
    paint(hx, 32, hx + 64, hy, 2)
    for x0, x1, y in PLATS[2]:
        d.rectangle((x0 & ~15, y & ~15, ((x1 + 15) & ~15) - 1, (y & ~15) + 15), fill=0)
    wreck(d, paint, PLATS[2])
    paint(hx, hy, hx + 64, hy + 64, 2)
    d.rectangle((0, FLOOR_Y, 256, 240), fill=1)
    for y in range(FLOOR_Y, 240):
        for x in range(256):
            t = y - FLOOR_Y - 1.5 * math.sin(x * math.tau / 32) - 2
            c = 3 if 0 <= t < 1.6 else 0 if t < -1 else 2 if math.sin(x * math.tau / 32 + y * math.tau / 16) > .2 else 1
            img.putpixel((x, y), c)
    return img, attr


def finish(img, attr, pals, used, title, reserve=()):
    """Quantize, then append `reserve` tiles. Returns chr (2 KB), nametable, tile ids of the reserve."""
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 255, 31), fill=0)
    q = quantize_panel(img, attr, pals, tile_base=BG_BASE, max_tiles=used - len(reserve))
    chr_ = bytearray(q["chr"])
    ids = []
    for t in reserve:
        ids.append(BG_BASE + len(chr_) // 16)
        chr_ += encode_nes_tile(t)
    nt = [list(q["nt"][r * 32:(r + 1) * 32]) for r in range(30)]
    for r in range(4):
        nt[r] = [0x20] * 32
    nt[3] = [0x02] * 32
    for c, s in ((1, "KAEL:"), (15, "LEV-07:")):
        nt[1][c:c + len(s)] = [ord(x) for x in s]
    return bytes(chr_), nt, bytes(q["attr"]), ids, q


def tiles8(g):
    return [[r[x:x + 8] for r in g[y:y + 8]] for y in range(0, len(g), 8) for x in range(0, len(g[0]), 8)]


def build_stages():
    """-> list of (chr pages, nametable bytes), extra tables dict, previews"""
    out, ex, prev = [], {}, []
    img, attr = stage_back()
    res = [t for k in ("shut", "open", "broken") for t in tiles8(grid(LOCKS[k]))]
    chr_, nt, at, ids, q = finish(img, attr, PALS[0], 128, "", res)
    for fx in FIN_X:                                       # use the reserved copies on screen too
        for j in range(4):
            nt[(LOCK_Y >> 3) + (j >> 1)][(fx + 8 >> 3) + (j & 1)] = ids[j]
    ex["lv_lock_t"] = ids
    out.append((chr_, bytes(b for r in nt for b in r) + at)); prev.append(q)

    img, attr = stage_belly()
    chr_, nt, at, ids, q = finish(img, attr, PALS[1], 128, "", ACID_TOP + [ACID_BODY])
    ex["lv_acid_t"] = ids
    ex["lv_gut_rows"] = [b for r in nt[20:25] for b in r]
    out.append((chr_, bytes(b for r in nt for b in r) + at)); prev.append(q)

    img, attr = stage_heart()
    chr_, nt, at, ids, q = finish(img, attr, PALS[2], 64, "")
    frames = []
    for o in (0, 1):
        frames.append(b"".join(encode_nes_tile(t) for t in tiles8(heart_grid(o))))
    for j in range(64):
        nt[(HEART[1] >> 3) + (j >> 3)][(HEART[0] >> 3) + (j & 7)] = 0xC0 + j
    out.append((chr_.ljust(1024, b"\0") + frames[0], bytes(b for r in nt for b in r) + at)); prev.append(q)
    return out, frames[1], ex, prev


def build_tables(ids, head, stages, ex):
    s = "; Generated by tools/leviathan_art.py - do not edit\n"
    for k, v in ids.items():
        s += f"{k} = ${v:02X}\n"
    s += fmt("lv_head", head)
    for i, (_, nt) in enumerate(stages):
        s += fmt(f"lv_nt{i}_rle", rle_encode(nt))
    for k, v in ex.items():
        s += fmt(k, v)
    s += fmt("lv_pals", [c for st in PALS for p in st for c in p])
    # Turbine patrol: a 64-step figure of eight
    s += fmt("lv_path_x", [round(128 + 84 * math.sin(i * math.tau / 64)) for i in range(64)])
    s += fmt("lv_path_y", [round(78 + 22 * math.sin(i * math.tau / 32)) for i in range(64)])
    return s


if __name__ == "__main__":
    spr, ids, head = build_sprites()
    st, _, _, prev = build_stages()
    W = Image.new("RGB", (256 * 3 + 16, 240 + 60), (30, 30, 40))
    for i, q in enumerate(prev):
        W.paste(q["preview"], (i * 264, 60))
    pc = {0: (0, 0, 0), 1: (0, 60, 70), 2: (60, 180, 200), 3: (255, 255, 255)}
    for f in range(2):
        for y, r in enumerate(render(24, 40, head_shapes(f))):
            for x, c in enumerate(r + r[::-1]):
                W.putpixel((f * 56 + x, 8 + y), pc[c])
    ph = {0: (0, 0, 0), 1: (92, 10, 0), 2: (182, 49, 32), 3: (255, 204, 197)}
    for f in range(2):
        for y, r in enumerate(heart_grid(f)):
            for x, c in enumerate(r):
                if y < 60:
                    W.putpixel((130 + f * 70 + x, y), ph[c])
                W.putpixel((264 * 2 + 96 + x, 60 + 48 + y), ph[c]) if f else None
    W = W.resize((W.width * 2, W.height * 2), 0)
    W.save("gen/previews/leviathan.png")
    print([len(c) // 16 for c, _ in st], len(spr) // 16, "sprite tiles", [len(rle_encode(n)) for _, n in st])
