#!/usr/bin/env python3
"""COLOSSUS ZERO - Boss 6 SOLARIS SERAPH art: the ice cathedral above the clouds, the six-winged
seraph (48x40, 2 wing frames, mirrored), danmaku stars and rings, choir beam, blasts."""
import math
from PIL import Image, ImageDraw
from tools.bastion_art import render
from tools.chitin_art import build_sprites as chitin_sprites
from tools.manga_art import quantize_panel
from tools.starduel_art import fmt, pat, to_tiles

BG_BASE, SPR_BASE = 0x60, 0x40
TOP = 4                                             # first screen row of the scene
PALS = [[0x0F, 0x01, 0x11, 0x21], [0x0F, 0x01, 0x03, 0x14], [0x0F, 0x07, 0x17, 0x27], [0x0F, 0x00, 0x10, 0x30]]


def seraph_shapes(flap):
    """Left half (24x40, centre line x = 24). Wings live in x 0..15, the body in 16..23."""
    f = 3 if flap else 0
    s = []

    def wing(root, tip, spread, n):
        """A fan of n feathers from root; the last is the leading edge."""
        (rx, ry), (tx, ty) = root, tip
        for i in range(n):
            t = i / max(1, n - 1)
            ex, ey = tx + (1 - t) * spread[0], ty + (1 - t) * spread[1]
            dx, dy = ex - rx, ey - ry
            ln = math.hypot(dx, dy); px, py = -dy / ln, dx / ln
            for c, w in ((1, 3.0), (2, 1.9), (3, .7)):
                m = .62
                s.append((c, [(rx, ry), (rx + dx * m + px * w, ry + dy * m + py * w),
                              (rx + dx * (1 - (c - 1) * .05), ry + dy * (1 - (c - 1) * .05)),
                              (rx + dx * m - px * w, ry + dy * m - py * w)]))
    wing((18, 24), (6, 37 - f), (6, 2), 3)              # lower pair
    wing((18, 19), (0, 22 + f), (3, 7), 3)              # middle pair
    wing((18, 16), (3, 1 + f), (-2, 10), 4)             # upper pair
    s += [(1, ('o', 24, 5.5, 8, 5.5)), (3, ('o', 24, 5.5, 7, 4.5)), (0, ('o', 24, 5.5, 5.2, 3))]           # halo
    s += [(1, [(24, 14), (18, 15), (16.4, 20), (18.4, 27), (20, 34), (24, 40)]),                             # robe
          (2, [(24, 15), (19, 16), (17.8, 20), (19.6, 27), (21.4, 34), (24, 38)]),
          (3, [(24, 24), (22.4, 26), (23, 33), (24, 36)]), (1, [(20, 18), (21, 18), (21.6, 30), (20.6, 28)])]
    s += [(1, ('o', 24, 11, 5.2, 5.6)), (2, ('o', 24, 11, 4, 4.6)), (3, [(24, 7), (21.4, 9), (24, 10)]),     # mask
          (0, [(20.4, 10.6), (23.2, 12.2), (20.8, 12.6)]),
          (1, ('o', 24, 20, 3.6, 3.6)), (3, ('o', 24, 20, 2.5, 2.5))]                                       # heart
    return s


def rose_window(d, cx, cy, k, line, petal):
    r = lambda v: (cx - v * k, cy - v * k, cx + v * k - 1, cy + v * k - 1)
    d.ellipse(r(46), outline=line, width=2)
    d.ellipse(r(41), outline=line)
    for i in range(12):
        a = math.tau * (i + .5) / 12
        x, y = cx - .5 + math.sin(a) * 32 * k, cy - .5 + math.cos(a) * 32 * k
        d.ellipse((x - 6.4 * k, y - 6.4 * k, x + 6.4 * k, y + 6.4 * k), outline=petal)
    d.ellipse(r(23), outline=line)
    for i in range(6):
        a = math.tau * i / 6
        d.line((cx - .5 + math.sin(a) * 9 * k, cy - .5 + math.cos(a) * 9 * k, cx - .5 + math.sin(a) * 23 * k, cy - .5 + math.cos(a) * 23 * k), fill=petal)
    d.ellipse(r(9), outline=line, width=2)


def scene():
    """256x240; only y 32..223 is shown."""
    img = Image.new("L", (256, 240), 0)
    d = ImageDraw.Draw(img)
    # Stars, all on the same spot of their tile
    import random
    rnd = random.Random(6)
    for i in range(34):
        x, y = rnd.randrange(5, 27) * 8, rnd.randrange(5, 21) * 8
        if i % 3:
            d.point((x + 3, y + 4), fill=2)
        else:
            d.line((x + 2, y + 4, x + 4, y + 4), fill=3); d.line((x + 3, y + 3, x + 3, y + 5), fill=3)
    d.ellipse((80, 40, 175, 135), fill=0)
    rose_window(d, 128, 88, 1, 2, 3)
    # Vaulted ceiling: a lintel with hanging icicles
    d.rectangle((0, 32, 255, 35), fill=2); d.line((0, 36, 255, 36), fill=1); d.line((0, 32, 255, 32), fill=3)
    for x in range(0, 256, 16):
        d.polygon([(x + 1, 37), (x + 6, 37), (x + 3, 46)], fill=2); d.line((x + 3, 37, x + 3, 43), fill=3)
        d.polygon([(x + 9, 37), (x + 13, 37), (x + 11, 41)], fill=1)
    # Clouds (64 px period)
    cl = [(6, 12), (20, 17), (36, 11), (50, 15)]
    for dy, c, crest in ((0, 0, 1), (6, 1, 2)):
        for x0 in range(-64, 256, 64):
            for x, r in cl:
                x2 = x0 + (x + dy * 4) % 64
                for o in (0, 64):
                    d.ellipse((x2 + o - r, 195 + dy - r * .55, x2 + o + r, 195 + dy + r * .55), fill=crest)
            for x, r in cl:
                x2 = x0 + (x + dy * 4) % 64
                for o in (0, 64):
                    d.ellipse((x2 + o - r, 196 + dy - r * .55, x2 + o + r, 196 + dy + r * .55), fill=c)
        d.rectangle((0, 198 + dy, 255, 208), fill=c)
    # Fluted ice columns either side
    for m in (0, 1):
        X = lambda a, b: (a, b) if not m else (255 - b, 255 - a)
        x0, x1 = X(0, 15)
        d.rectangle((x0, 37, x1, 207), fill=1)
        for a, b, c in ((2, 4, 2), (3, 3, 3), (7, 9, 2), (8, 8, 3), (12, 13, 2), (15, 15, 0)):
            p, q = X(a, b); d.rectangle((p, 40, q, 207), fill=c)
        for y in (48, 120, 192):                    # collars
            d.rectangle((x0, y, x1, y + 7), fill=2); d.line((x0, y, x1, y), fill=3); d.line((x0, y + 7, x1, y + 7), fill=0)
    # Balcony
    d.rectangle((0, 208, 255, 223), fill=0)
    d.rectangle((0, 208, 255, 211), fill=3); d.line((0, 212, 255, 212), fill=1)
    for x in range(0, 256, 16):
        d.rectangle((x + 6, 213, x + 9, 220), fill=2); d.line((x + 7, 213, x + 7, 220), fill=3)
        d.arc((x - 6, 212, x + 5, 222), 180, 360, fill=1)
    d.rectangle((0, 221, 255, 223), fill=2)
    attr = [[0] * 16 for _ in range(15)]
    for by in range(15):
        for bx in range(16):
            x, y = bx * 16 + 8, by * 16 + 8
            if y < 32:
                attr[by][bx] = 3
            elif y >= 208:
                attr[by][bx] = 2
            elif 80 <= x < 176 and 48 <= y < 144:
                attr[by][bx] = 1
    return img, attr


def build_bg():
    img, attr = scene()
    q = quantize_panel(img, attr, PALS, tile_base=BG_BASE, max_tiles=160, important_box=[(10, 5, 21, 16)])
    return bytes(q["chr"]), [q["nt"][i] for i in range(TOP * 32, 28 * 32)], bytes(q["attr"]), q


def build_sprites():
    tiles, ids = [], {}

    def add(name, ts):
        ids[name] = SPR_BASE + len(tiles)
        tiles.extend(ts)
    for n, f in (("SS_BODY0", 0), ("SS_BODY1", 1)):
        add(n, to_tiles(render(24, 40, seraph_shapes(f))))
    # Danmaku: star and ring, two frames each; solid white cores stay readable on any sky
    add("SS_STAR", pat(["...22...", "...33...", "..2332..", "23333332", "23333332", "..2332..", "...33...", "...22..."]) +
                   pat(["2......2", ".23..32.", ".333333.", "..3333..", "..3333..", ".333333.", ".23..32.", "2......2"]))
    add("SS_RING", pat(["..2222..", ".233332.", "23322332", "232..232", "232..232", "23322332", ".233332.", "..2222.."]) +
                   pat(["........", "..2222..", ".233332.", ".232232.", ".232232.", ".233332.", "..2222..", "........"]))
    add("SS_SHOT", pat(["...33...", "..3333..", "..2332..", "..2332..", "...22...", "...22...", "...11...", "...11..."]))
    add("SS_CORE", pat(["........", "...22...", "..2332..", ".233332.", ".233332.", "..2332..", "...22...", "........"]))
    add("SS_BEAM", pat([".1223333", "..122333", ".1223333", "1.122333", ".1223333", "..122333", ".1223333", "1.122333"]))
    old, oid = chitin_sprites()
    b = (oid["CS_BOOM"] - SPR_BASE) * 16
    add("SS_BOOM", [old[b + i * 16:b + i * 16 + 16] for i in range(4)])
    assert len(tiles) <= 64, len(tiles)
    return b"".join(tiles), ids


def build_tables(ids, nt, attr):
    s = "; Generated by tools/solaris_art.py - do not edit\n"
    for k, v in ids.items():
        s += f"{k} = ${v:02X}\n"
    return s + fmt("ss_nt", nt) + fmt("ss_attr", attr) + fmt("ss_pals", [c for p in PALS for c in p])


if __name__ == "__main__":
    c, nt, attr, q = build_bg()
    W = Image.new("RGB", (256, 240))
    W.paste(q["preview"], (0, 0))
    cols = [(0, 0, 0), (0, 64, 77), (72, 205, 222), (255, 255, 255)], [(0, 0, 0), (80, 30, 0), (240, 150, 40), (255, 255, 255)]
    for f in (0, 1):
        g = render(24, 40, seraph_shapes(f))
        for y, r in enumerate(g):
            for x, v in enumerate(r):
                if v:
                    for X in (x, 47 - x):
                        W.putpixel(((40 if f else 104) + X, (150 if f else 36) + y), cols[x >= 16][v])
    W.resize((1024, 960), 0).save("gen/previews/solaris.png")
    spr, ids = build_sprites()
    print(len(c) // 16, "BG tiles", len(spr) // 16, "sprite tiles", ids)
