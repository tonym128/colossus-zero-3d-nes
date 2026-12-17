#!/usr/bin/env python3
"""COLOSSUS ZERO - the eight victory panels, one quiet scene per fallen Colossus.

256x128, four palettes; the cinema code always loads palette 3 as ice blue, so Kael wears it.
Tiles: 32 shared by all eight panels, plus up to 88 of a panel's own (placed by build_full_assets.py).
"""
import math
from PIL import Image, ImageDraw
from tools.manga_art import NES_RGB, _scaled, _tile_dist, draw_panel_frame, draw_tile_aligned_halftone as tone, encode_nes_tile

W, H = 256, 128
KAEL = [0x0F, 0x01, 0x2C, 0x30]
COMMON, OWN = 32, 88


class Scene:
    def __init__(s, *pals):
        s.img = Image.new("L", (W, H), 0); s.d = ImageDraw.Draw(s.img)
        s.attr = [[0] * 16 for _ in range(8)]
        s.pals = [list(p) for p in pals] + [KAEL]

    def paint(s, x0, y0, x1, y1, p):
        for by in range(y0 // 16, (y1 + 15) // 16):
            for bx in range(x0 // 16, (x1 + 15) // 16):
                s.attr[by][bx] = p

    def shapes(s, half, k, x, y, mirror=True, w=24, swap=None):
        """A boss from its own sprite shapes (left half), enlarged; top left corner of the half at (x, y)."""
        n = round(w * k)
        a, m = Image.new("L", (n, H), 0), Image.new("L", (n, H), 0)
        da, dm = ImageDraw.Draw(a), ImageDraw.Draw(m)
        for c, kind, pts in _scaled(half, k, 0, y):
            c = swap[c] if swap else c
            for dr, v in ((da, c), (dm, 255)):
                (dr.ellipse if kind == 'o' else dr.polygon)(pts, fill=v)
        s.img.paste(a, (x, 0), m)
        if mirror:
            f = Image.FLIP_LEFT_RIGHT
            s.img.paste(a.transpose(f), (x + n, 0), m.transpose(f))

    def kael(s, gem=False):
        """Kael from behind on a ledge, always on the same tiles; holds the core up if gem."""
        x, y, m = 48, 95, 1
        s.d.rectangle((8, 32, 79, 95), fill=0); s.paint(16, 32, 80, 96, 3)
        P = lambda *p: [(x + m * a, y + b) for a, b in p]
        d = s.d
        d.polygon(P((-5, -22), (5, -22), (7, 0), (2, 0), (0, -12), (-2, 0), (-7, 0)), fill=1)
        d.line(P((5, -22), (7, 0)), fill=2)
        d.polygon(P((-7, -37), (7, -37), (6, -20), (-6, -20)), fill=1); d.line(P((7, -36), (6, -20)), fill=2)
        d.polygon(P((-4, -38), (-22, -33), (-26, -24), (-17, -28), (-5, -33)), fill=3)                    # scarf
        d.ellipse((x - 6, y - 49, x + 6, y - 37), fill=2, outline=1); d.line(P((1, -45), (6, -45)), fill=3, width=2)
        if gem:
            d.line(P((6, -35), (14, -46)), fill=2, width=4)
            gx, gy = x + m * 16, y - 53
            d.polygon([(gx, gy - 9), (gx + 7, gy), (gx, gy + 9), (gx - 7, gy)], fill=3); d.polygon([(gx, gy - 5), (gx + 3, gy), (gx, gy + 5), (gx - 3, gy)], fill=2)
        else:
            d.line(P((7, -35), (10, -20)), fill=2, width=3)


def ferro():
    """Dawn in the quarry: the drill lies still, Kael lifts the Mag-Claw."""
    s = Scene([0x0F, 0x07, 0x27, 0x37], [0x0F, 0x06, 0x17, 0x27], [0x0F, 0x07, 0x17, 0x38]); d = s.d
    tone(s.img, 8, 8, 248, 32, "sparse", 1); tone(s.img, 8, 32, 248, 80, "checker", 1)
    d.ellipse((120, 24, 183, 87), fill=3); d.ellipse((126, 30, 177, 81), outline=2)
    for x0, y in ((96, 64), (208, 56)):
        d.polygon([(x0, 88), (x0 + 4, y), (x0 + 28, y), (x0 + 39, 88)], fill=1); d.line((x0 + 4, y, x0 + 28, y), fill=2)
    d.rectangle((8, 80, 247, 119), fill=1); d.line((8, 80, 247, 80), fill=2)
    # Segments of the wyrm, then the drill head nose down
    for i, (x, y, r) in enumerate(((232, 98, 12), (210, 92, 14), (186, 90, 16))):
        d.ellipse((x - r, y - r, x + r, y + r), fill=2, outline=0); d.ellipse((x - r // 2, y - r // 2, x + r // 2, y + r // 2), fill=1, outline=0)
    d.polygon([(176, 76), (150, 80), (112, 112), (152, 116), (182, 106)], fill=2, outline=0)
    for k in range(4):
        d.line((126 + k * 12, 100 - k * 6, 134 + k * 12, 114), fill=0, width=2)
    d.rectangle((160, 86, 170, 92), fill=0)                             # dark eye
    s.paint(112, 80, 256, 128, 1)
    d.rectangle((8, 32, 79, 95), fill=0)
    d.rectangle((8, 96, 87, 119), fill=1); d.rectangle((8, 96, 87, 98), fill=2)
    s.kael(True)
    return s


def hydro():
    """The conduit runs clean again, pouring out of a cracked shell."""
    s = Scene([0x0F, 0x0C, 0x1C, 0x3C], [0x0F, 0x08, 0x1A, 0x39], [0x0F, 0x01, 0x11, 0x31]); d = s.d
    for x in range(8, 248, 48):                                         # aqueduct arches
        d.rectangle((x, 16, x + 47, 23), fill=2); d.line((x, 16, x + 47, 16), fill=3)
        d.rectangle((x, 24, x + 7, 79), fill=1); d.arc((x + 7, 24, x + 47, 56), 180, 360, fill=1, width=3)
    d.rectangle((8, 96, 247, 119), fill=1)
    for y in (98, 106, 114):
        for x in range(8, 248, 16):
            d.line((x, y, x + 5, y), fill=2); d.line((x + 8, y + 3, x + 11, y + 3), fill=3)
    s.paint(0, 96, 256, 128, 2)
    # The shell: a dome split down the middle, water falling through the crack
    d.pieslice((128, 36, 240, 156), 180, 360, fill=1); d.pieslice((132, 40, 236, 152), 180, 360, fill=2)
    for r in (40, 28):
        d.arc((184 - r, 96 - r, 184 + r, 96 + r), 180, 360, fill=1, width=3)
    for a in (205, 235, 305, 335):
        x, y = 184 + math.cos(math.radians(a)) * 52, 96 + math.sin(math.radians(a)) * 52
        d.line((184, 96, x, y), fill=1, width=2)
    d.rectangle((128, 96, 240, 100), fill=1)
    s.paint(128, 32, 240, 96, 1)
    d.rectangle((176, 32, 191, 95), fill=0)
    for x in range(176, 192, 4):
        d.line((x + 1, 36, x + 1, 112), fill=2); d.line((x + 2, 40, x + 2, 112), fill=3)
    s.paint(176, 32, 192, 112, 2)
    for x, r in ((170, 5), (184, 8), (198, 5)):
        d.ellipse((x - r, 108 - r // 2, x + r, 108 + r // 2), fill=3)
    d.rectangle((8, 96, 87, 103), fill=0); d.rectangle((8, 96, 87, 99), fill=2); d.line((8, 96, 87, 96), fill=3)
    s.kael(True)
    return s


def monolith():
    """A crown of stone sinks into the cooling kiln; the orbs roll free."""
    s = Scene([0x0F, 0x06, 0x16, 0x27], [0x0F, 0x00, 0x10, 0x30], [0x0F, 0x07, 0x16, 0x28]); d = s.d
    tone(s.img, 8, 8, 248, 56, "sparse", 1)
    d.polygon([(248, 88), (248, 52), (224, 40), (196, 88)], fill=1)
    d.line((222, 41, 226, 88), fill=3, width=2)
    d.polygon([(112, 96), (112, 48), (124, 32), (132, 48), (146, 28), (158, 48), (172, 32), (180, 50), (196, 36), (200, 96)], fill=2, outline=1)
    d.rectangle((120, 60, 192, 96), fill=2); d.line((113, 58, 199, 58), fill=1, width=2)
    for x in (130, 168):                                                # shut eyes
        d.rectangle((x, 70, x + 15, 73), fill=1); d.line((x, 69, x + 15, 69), fill=3)
    d.line([(150, 30), (154, 46), (146, 58), (158, 76), (150, 96)], fill=0, width=3); d.line([(152, 30), (156, 46), (148, 58), (160, 76), (152, 96)], fill=3)
    s.paint(112, 16, 208, 96, 1)
    d.rectangle((8, 92, 247, 119), fill=2)
    for x in range(0, 256, 32):
        d.arc((x, 86, x + 31, 100), 180, 360, fill=3, width=2); d.ellipse((x + 4, 108, x + 15, 112), fill=3); d.ellipse((x + 20, 102, x + 25, 104), fill=1)
    s.paint(0, 96, 256, 128, 2)
    for x, y, r in ((218, 98, 8), (94, 100, 7), (236, 108, 7)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=3, outline=1); d.ellipse((x - 4, y - 5, x, y - 1), fill=0)
    d.rectangle((8, 86, 87, 103), fill=0); d.rectangle((8, 96, 87, 103), fill=1); d.line((8, 96, 87, 96), fill=3)
    s.kael()
    return s


def chitin():
    """The queen sleeps under the moon; her silk drifts up to mend the sky."""
    from tools.chitin_art import portrait
    s = Scene([0x0F, 0x04, 0x14, 0x35], [0x0F, 0x04, 0x17, 0x27], [0x0F, 0x04, 0x1C, 0x3C]); d = s.d
    for i, x in enumerate(range(152, 248, 24)):                          # threads of light
        for y in range(8, 72, 8):
            d.line((x + 3, y, x + 4, y + 4), fill=1 + (i & 1)); d.line((x + 4, y + 4, x + 3, y + 8), fill=1 + (i & 1))
    # Her own wings, folded flat (portrait squashed to half height)
    p, _ = portrait()
    q = p.crop((8, 40, 248, 136)).resize((144, 56), Image.NEAREST)
    m = q.point(lambda v: 255 if v else 0)
    s.img.paste(q, (96, 56), m)
    s.paint(96, 48, 240, 112, 1); s.paint(160, 48, 176, 112, 0)
    for mx in (112, 208):
        s.paint(mx, 64, mx + 16, 96, 2)
    d.rectangle((8, 96, 247, 119), fill=1)
    for x in range(8, 248, 8):
        d.line((x + 2, 98, x + 2, 102), fill=2); d.line((x + 5, 108, x + 5, 111), fill=2)
    s.paint(0, 96, 256, 128, 0)
    for x, y in ((140, 36), (188, 20), (212, 44)):                      # newborn moths
        d.polygon([(x, y), (x - 6, y - 5), (x - 5, y + 2)], fill=3); d.polygon([(x, y), (x + 6, y - 5), (x + 5, y + 2)], fill=3)
    s.kael()
    d.ellipse((96, 12, 127, 43), fill=3); d.ellipse((104, 9, 135, 40), fill=0)
    return s


def vex():
    """Three eyes closed in the sand; the last prism throws its light at three dark shapes in the sky."""
    s = Scene([0x0F, 0x03, 0x13, 0x36], [0x0F, 0x07, 0x27, 0x38], [0x0F, 0x0C, 0x2A, 0x37]); d = s.d
    tone(s.img, 8, 8, 248, 40, "sparse", 1); tone(s.img, 8, 40, 248, 80, "checker", 1)
    for x, r in ((104, 9), (152, 11), (204, 9)):                        # warlords still out there
        d.ellipse((x - r, 24 - r, x + r, 24 + r), fill=0, outline=2); d.line((x - 4, 24, x + 4, 24), fill=3, width=2)
    d.rectangle((8, 80, 247, 119), fill=2); d.line((8, 80, 247, 80), fill=3)
    d.rectangle((8, 81, 87, 95), fill=0); d.line((8, 96, 87, 96), fill=3)
    for x in range(8, 248, 32):
        d.line((x, 112, x + 15, 108), fill=1); d.line((x + 15, 108, x + 31, 112), fill=1)
    s.paint(0, 80, 256, 128, 1)
    # Broken obelisk face with three shut eyes
    d.rectangle((128, 48, 239, 79), fill=0)
    d.polygon([(128, 111), (144, 48), (223, 48), (239, 111)], fill=1); d.polygon([(133, 111), (147, 52), (220, 52), (234, 111)], fill=2)
    d.rectangle((144, 48, 223, 55), fill=3); d.line((144, 56, 223, 56), fill=1)
    d.line((128, 112, 239, 112), fill=1)
    for x in (144, 176, 208):
        x -= x // 200 * 4
        d.arc((x, 78, x + 18, 92), 0, 180, fill=1, width=3)
        for k in (4, 9, 14):
            d.line((x + k, 92, x + k, 95), fill=1)
    d.line([(170, 56), (166, 68), (172, 78), (166, 110)], fill=0, width=2)
    s.paint(128, 48, 240, 80, 1)
    s.kael(True)
    return s


def solaris():
    """Feathers come down like snow over a broken halo; a crack opens in the sky."""
    from tools.solaris_art import seraph_shapes
    s = Scene([0x0F, 0x01, 0x11, 0x31], [0x0F, 0x07, 0x27, 0x30], [0x0F, 0x05, 0x15, 0x36]); d = s.d
    d.line([(232, 8), (216, 24), (226, 34), (208, 52), (214, 60)], fill=2, width=5); d.line([(232, 8), (216, 24), (226, 34), (208, 52), (214, 60)], fill=3, width=2)
    s.paint(208, 0, 240, 64, 2)
    for x, y in ((96, 16), (128, 32), (160, 16), (184, 40), (104, 56)):    # feathers, all one tile pair
        d.polygon([(x, y + 1), (x + 6, y + 2), (x + 12, y + 8), (x + 5, y + 7)], fill=2); d.line((x, y + 1, x + 14, y + 10), fill=3)
    s.shapes(seraph_shapes(0), 1.6, 122, 46)
    s.paint(144, 48, 176, 112, 1)
    d.rectangle((146, 40, 174, 62), fill=0)                             # no halo any more
    d.ellipse((147, 52, 172, 78), fill=1); d.ellipse((149, 54, 170, 76), fill=2)
    d.line((152, 66, 158, 68), fill=0, width=2); d.line((161, 68, 167, 66), fill=0, width=2)
    d.arc((200, 84, 240, 104), 20, 300, fill=2, width=4); s.paint(192, 80, 240, 112, 1)
    for x in range(-16, 256, 32):                                       # cloud bank
        d.ellipse((x, 96, x + 35, 124), fill=1); d.arc((x, 96, x + 35, 124), 190, 350, fill=2, width=2)
    d.rectangle((8, 112, 247, 119), fill=1)
    s.paint(0, 96, 256, 128, 0)
    d.rectangle((8, 96, 87, 111), fill=1); d.line((8, 96, 87, 96), fill=2)
    s.kael(True)
    return s


def leviathan():
    """Sunrise on Trench Shore: Kael walks out between the teeth."""
    from tools.leviathan_art import head_shapes
    s = Scene([0x0F, 0x06, 0x16, 0x37], [0x0F, 0x0C, 0x1C, 0x3C], [0x0F, 0x01, 0x11, 0x37]); d = s.d
    d.pieslice((80, 32, 143, 95), 180, 360, fill=3)
    tone(s.img, 8, 8, 248, 24, "sparse", 1)
    for y, c in ((32, 1), (44, 2), (54, 1)):
        for x in range(8, 248, 16):
            if x >= 80 and not 80 <= x < 232:
                d.line((x, y, x + 9, y), fill=c)
    d.rectangle((8, 64, 247, 95), fill=1)
    for y in (68, 76, 84):
        for x in range(8, 248, 16):
            d.line((x + (y & 8), y, x + (y & 8) + 6, y), fill=3 if 88 <= x < 136 else 2)
    s.paint(0, 64, 256, 96, 2)
    d.rectangle((8, 96, 247, 119), fill=2); d.line((8, 96, 247, 96), fill=3)
    for x in range(8, 248, 16):
        d.point((x + 3, 102), fill=1); d.point((x + 11, 110), fill=1); d.point((x + 6, 116), fill=3)
    s.paint(0, 96, 256, 128, 0)
    s.shapes(head_shapes(1), 1.7, 152, 27)
    s.paint(144, 16, 240, 96, 1)
    s.kael()
    return s


def kraal():
    """The warlord on his knees, his banners burning; across the waste the pink gate lights up."""
    from tools.bastion_art import kraal_shapes
    s = Scene([0x0F, 0x06, 0x16, 0x27], [0x0F, 0x07, 0x00, 0x10], [0x0F, 0x05, 0x25, 0x30]); d = s.d
    tone(s.img, 8, 8, 248, 72, "sparse", 1)
    d.rectangle((96, 24, 119, 87), fill=1); d.rectangle((100, 24, 115, 87), fill=2); d.rectangle((104, 40, 111, 87), fill=3)
    d.polygon([(92, 24), (108, 12), (124, 24)], fill=2)
    for y in (32, 33):
        d.line((102, y, 113, y), fill=3)
    s.paint(96, 0, 128, 96, 2)
    d.rectangle((8, 88, 247, 119), fill=1); d.line((8, 88, 247, 88), fill=2)
    for x in range(8, 248, 32):
        d.line((x, 104, x + 12, 104), fill=0); d.line((x + 16, 112, x + 28, 112), fill=0)
    for x in (136, 232):                                                # poles with burning cloth
        d.rectangle((x, 16, x + 2, 88), fill=2)
        d.polygon([(x + 3, 18), (x + 13, 20), (x + 9, 32), (x + 12, 40), (x + 3, 44)], fill=3); d.polygon([(x + 3, 24), (x + 8, 26), (x + 3, 38)], fill=2)
    s.shapes(kraal_shapes(1), 1.6, 152, 56)
    s.paint(144, 48, 240, 128, 1)
    d.rectangle((152, 48, 175, 71), fill=0)                             # a horn and shoulder gone
    d.line([(160, 74), (166, 70), (174, 72)], fill=3, width=2)
    d.rectangle((144, 112, 239, 119), fill=1); d.line((144, 112, 239, 112), fill=3)
    d.rectangle((8, 88, 87, 95), fill=0); d.line((8, 96, 87, 96), fill=2)
    s.kael(True)
    return s


SCENES = [ferro, hydro, monolith, chitin, vex, solaris, leviathan, kraal]


def pack():
    """-> (shared chr, [dict(nt, attr, palettes, chr, preview)]). nt holds ('c', i) shared or ('o', i) own tiles."""
    from collections import Counter
    cut, use = [], Counter()
    for fn in SCENES:
        s = fn(); s.d = ImageDraw.Draw(s.img); draw_panel_frame(s.d, W, H)
        px = s.img.load()
        ts = [tuple(tuple(px[x * 8 + i, y * 8 + j] for i in range(8)) for j in range(8)) for y in range(16) for x in range(32)]
        cut.append((s, ts))
        for t in set(ts):
            use[t] += 1000
        for t in ts:
            use[t] += 1
    common = [t for t, n in use.most_common(COMMON)]
    out = []
    for s, ts in cut:
        own = Counter(t for t in ts if t not in common)
        hero = {t for i, t in enumerate(ts) if s.attr[(i // 32) // 2][(i % 32) // 2] == 3}
        near, keep = {}, list(own)
        dist = {}
        while len(keep) > OWN:                                          # fold the closest pair until it fits
            best = None
            for t in keep:
                if t in hero:                                           # Kael is never approximated
                    continue
                for u in common + keep:
                    if u is not t:
                        d = dist.setdefault((t, u), _tile_dist(t, u)) * own[t]
                        if best is None or d < best[0]:
                            best = (d, t, u)
            _, t, u = best
            keep.remove(t); near[t] = u; own[u] += own[t]
            for v, w in near.items():
                if w == t:
                    near[v] = u
        nt = [near.get(t, t) for t in ts]
        prev = Image.new("RGB", (W, H)); pp = prev.load()
        for i, t in enumerate(nt):
            pal = s.pals[s.attr[(i // 32) // 2][(i % 32) // 2]]
            for j in range(8):
                for k in range(8):
                    pp[i % 32 * 8 + k, i // 32 * 8 + j] = NES_RGB[pal[t[j][k]]]
        g = s.attr
        attr = bytes(g[y * 2][x * 2] | g[y * 2][x * 2 + 1] << 2 | g[y * 2 + 1][x * 2] << 4 | g[y * 2 + 1][x * 2 + 1] << 6 for y in range(4) for x in range(8))
        out.append(dict(nt=[('c', common.index(t)) if t in common else ('o', keep.index(t)) for t in nt], attr=attr, palettes=s.pals,
                        chr=[encode_nes_tile(t) for t in keep], tile_count=len(keep) + COMMON, preview=prev, lost=len(near)))
    return [encode_nes_tile(t) for t in common], out


if __name__ == "__main__":
    c, ps = pack()
    M = Image.new("RGB", (W * 2 + 8, H * 4 + 24), (40, 40, 40))
    for i, p in enumerate(ps):
        M.paste(p["preview"], (i % 2 * (W + 8), i // 2 * (H + 8))); print(SCENES[i].__name__, len(p["chr"]), "own, approximated", p["lost"])
    M.resize((M.width * 2, M.height * 2), 0).save("gen/previews/victory.png")
