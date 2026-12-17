#!/usr/bin/env python3
"""COLOSSUS ZERO - Boss 4 CHITIN-VEIL art: the Loom Queen hidden under her silk, and the stinger.

The field is 30x23 cells of 8x8. Every palette keeps colour 1 for silk, so the veil looks the
same everywhere while the portrait underneath uses four palettes.
"""
import math
from PIL import Image, ImageDraw
from tools.bastion_art import render
from tools.manga_art import encode_nes_tile, quantize_panel
from tools.starduel_art import fmt, pat, quarter, to_tiles

BG_BASE, SPR_BASE = 0x60, 0x40
COLS, ROWS, TOP = 30, 23, 5                 # cells; first field row on screen (column 1 is the first)
SILK = 0x04
PALS = [[0x0F, 0x00, 0x10, 0x30], [0x0F, SILK, 0x17, 0x27], [0x0F, SILK, 0x1C, 0x3C], [0x0F, SILK, 0x15, 0x36]]


def portrait():
    """256x240 canvas; only x 8..247, y 40..223 is ever shown."""
    img = Image.new("L", (256, 240), 0)
    d = ImageDraw.Draw(img)
    half = Image.new("L", (128, 240), 0)
    h = ImageDraw.Draw(half)
    # Fore wing, hind wing (left half; centre line x = 128)
    h.polygon([(118, 96), (92, 56), (52, 44), (14, 50), (10, 78), (28, 112), (60, 130), (118, 126)], fill=2)
    h.polygon([(110, 98), (88, 64), (54, 52), (22, 57), (19, 76), (34, 104), (62, 121), (110, 119)], fill=1)
    h.polygon([(118, 124), (64, 134), (34, 158), (32, 192), (56, 214), (88, 204), (112, 166)], fill=2)
    h.polygon([(112, 132), (68, 141), (42, 162), (41, 188), (58, 205), (84, 196), (106, 162)], fill=1)
    for a, b in (((116, 102), (82, 70)), ((116, 108), (82, 90)), ((116, 114), (82, 112)), ((112, 130), (98, 158)), ((110, 140), (98, 190))):
        h.line((a, b), fill=3, width=1)
    # Eye spots
    for x, y, w, r in ((56, 88, 24, 21), (72, 176, 24, 14)):
        h.rectangle((x - w, y - min(w, r + 2), x + w - 1, y + min(w, r + 2) - 1), fill=1)
        for k, c in ((r, 2), (r - 5, 0), (r - 8, 2), (r - 12, 3)):
            if k > 0:
                h.ellipse((x - k, y - k, x + k - 1, y + k - 1), fill=c)
    # Antenna
    h.arc((84, 34, 150, 96), 170, 262, fill=3, width=2)
    img.paste(half, (0, 0))
    img.paste(half.transpose(Image.FLIP_LEFT_RIGHT), (128, 0))
    # Body: fur collar, thorax, banded abdomen, face
    d.ellipse((108, 88, 147, 134), fill=2, outline=1)
    d.ellipse((112, 126, 143, 212), fill=2, outline=1)
    for y in range(138, 208, 12):
        d.line((114, y, 141, y), fill=1, width=3)
    d.polygon([(124, 206), (131, 206), (128, 223)], fill=3)
    d.ellipse((112, 64, 143, 98), fill=2, outline=1)
    d.polygon([(113, 74), (125, 82), (123, 92), (114, 86)], fill=3)
    d.polygon([(142, 74), (130, 82), (132, 92), (141, 86)], fill=3)
    d.ellipse((120, 104, 135, 119), fill=3, outline=1)
    attr = [[1] * 16 for _ in range(15)]
    for by in range(15):
        for bx in range(16):
            x, y = bx * 16 + 8, by * 16 + 8
            mx = min(x, 255 - x)
            if y < 32:
                attr[by][bx] = 0
            elif 112 <= x < 144:
                attr[by][bx] = 3
            elif (32 <= mx < 80 and 64 <= y < 112) or (48 <= mx < 96 and 160 <= y < 192):
                attr[by][bx] = 2
            elif y >= 128:
                attr[by][bx] = 3
    return img, attr


SILK_T = ["1...1...", ".1.1.1.1", "..1...1.", ".1.1.1.1", "1...1...", ".1.1.1.1", "..1...1.", ".1.1.1.1"]
CUT_T = ["........", ".33..33.", ".333333.", "..3333..", "..3333..", ".333333.", ".33..33.", "........"]
EDGE_T = ["22222222", "2......2", "2.3333.2", "2.3..3.2", "2.3..3.2", "2.3333.2", "2......2", "22222222"]


def build_field():
    img, attr = portrait()
    q = quantize_panel(img, attr, PALS, tile_base=BG_BASE, max_tiles=157, important_box=[(11, 8, 20, 27), (4, 8, 9, 13), (22, 8, 27, 13), (6, 20, 11, 23), (20, 20, 25, 23)])
    chr_ = bytearray(q["chr"])
    ids = {}
    for n, t in (("CT_SILK", SILK_T), ("CT_CUT", CUT_T), ("CT_EDGE", EDGE_T)):
        ids[n] = BG_BASE + len(chr_) // 16
        chr_ += pat(t)[0]
    nt = q["nt"]
    art = [nt[(TOP + r) * 32 + c] for r in range(ROWS) for c in range(32)]
    return bytes(chr_), ids, art, bytes(q["attr"]), q


def stinger(up):
    """24x24 moth, wings up or down."""
    w = -1 if up else 1
    s = []
    for m in (1, -1):
        def X(p):
            return [(12 + m * (x - 12), y) for x, y in p]
        if up:
            s += [(1, X([(13, 12), (17, 1), (24, 0), (23.4, 9), (15, 15)])), (2, X([(14.5, 11), (18, 3), (22.4, 2), (21.8, 8)])),
                  (1, X([(13, 13), (21, 13), (20, 20), (14, 17)])), (2, X([(14.6, 14), (19.4, 14.4), (18.4, 18)]))]
        else:
            s += [(1, X([(13, 9), (22, 7), (24, 14), (21, 19), (14, 14)])), (2, X([(15, 10), (21, 9), (22, 14), (19.6, 16)])),
                  (1, X([(13, 13), (17, 17), (18, 23), (13.4, 19)])), (2, X([(14, 15), (16, 18), (16, 20)]))]
        s += [(3, X([(13, 5), (16, 1), (16.6, 1.8), (13.8, 6)]))]
    s += [(1, ('o', 12, 13, 3.4, 8)), (3, ('o', 12, 11, 2.2, 3)), (2, ('o', 12, 17, 2, 3.4)), (1, ('o', 12, 6.6, 3, 2.6)),
          (3, ('o', 10.8, 6.4, .9, 1)), (3, ('o', 13.2, 6.4, .9, 1)), (3, [(11, 20), (13, 20), (12, 24)])]
    return render(24, 24, s)


def build_sprites():
    tiles, ids = [], {}

    def add(name, ts):
        ids[name] = SPR_BASE + len(tiles)
        tiles.extend(ts)
    add("CS_QUEEN", to_tiles(stinger(True)) + to_tiles(stinger(False)))
    add("CS_SPARK", pat(["3..33..3", ".332233.", "..2112..", "32133123", "32133123", "..2112..", ".332233.", "3..33..3"]) +
                    pat(["...33...", "3.2332.3", ".231132.", ".313313.", ".313313.", ".231132.", "3.2332.3", "...33..."]))
    import random
    rnd = random.Random(8)
    n1 = [[rnd.random() for _ in range(8)] for _ in range(8)]

    def boom(r_out, r_in, hot, keep):
        def f(dx, dy):
            r = math.hypot(dx, dy) + (n1[int(dy + 7.5)][int(dx + 7.5)] - 0.5) * 2.2
            if r > r_out or r < r_in or n1[int(dx + 7.5)][int(dy + 7.5)] > keep:
                return 0
            return 3 if r < hot else 2 if r < hot + 2.4 else 1
        return quarter(f)
    add("CS_BOOM", [boom(4.6, 0, 4, 1), boom(8.2, 0, 4.2, 1), boom(9.4, 3.2, 4.4, .8), boom(10.4, 6, 5, .5)])
    assert len(tiles) <= 64
    return b"".join(tiles), ids


def build_tables(ids, bids, art, attr):
    s = "; Generated by tools/chitin_art.py - do not edit\n"
    for k, v in {**ids, **bids}.items():
        s += f"{k} = ${v:02X}\n"
    s += fmt("cv_art", art) + fmt("cv_attr", attr) + fmt("cv_pals", [c for p in PALS for c in p])
    # Heading 0..15 clockwise from up, at three speeds
    v = [round(sp * math.sin(a * math.tau / 16) * 256) for sp in (.9, 1.2, 1.55) for a in range(16)]
    s += fmt("cv_vel_lo", [x & 255 for x in v]) + fmt("cv_vel_hi", [(x >> 8) & 255 for x in v])
    return s


if __name__ == "__main__":
    c, ids, art, attr, q = build_field()
    W = Image.new("RGB", (256 + 60, 240), (40, 40, 50))
    W.paste(q["preview"], (0, 0))
    pc = {0: (0, 0, 0), 1: (90, 20, 0), 2: (240, 150, 40), 3: (255, 255, 255)}
    for f in (0, 1):
        for y, r in enumerate(stinger(f == 0)):
            for x, v in enumerate(r):
                W.putpixel((262 + f * 26 + x, 40 + y), pc[v])
    W.resize((W.width * 3, W.height * 3), 0).save("gen/previews/chitin.png")
    print(len(c) // 16, "BG tiles", len(build_sprites()[0]) // 16, "sprite tiles")
