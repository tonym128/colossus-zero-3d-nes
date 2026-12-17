#!/usr/bin/env python3
"""COLOSSUS ZERO - Boss 8 STAR DUEL art, arenas & physics tables.

Emits:
  gen/starduel_chr.inc     (BANK20 @ $A000: sprite CHR, 3 planets, 3 arena nametables)
  gen/starduel_tables.inc  (BANK15 @ $8000: trig / gravity / orbit tables + tile ids)
"""
import math
import random
from PIL import Image, ImageDraw
from tools.manga_art import rle_encode, encode_nes_tile

SS = 16                       # supersampling per pixel

# World geometry (shared with boss8_starduel.s through the .inc)
WORLD_TOP, WORLD_H = 40, 192
PLANET_X, PLANET_Y = 128, 136
PLANET_R = 20.5               # ocean and lava worlds; sd_ship_rp / sd_bul_rp in boss8_starduel.s match it


# ---------------------------------------------------------------- helpers
def render_rotated(size, angle_deg, shapes):
    """shapes: list of (color, polygon | ('o', x, y, r)) in ship space (up = -y), painted in order."""
    big = size * SS
    img = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(img)
    a = math.radians(angle_deg)
    ca, sa = math.cos(a), math.sin(a)

    def tr(x, y):
        return ((x * ca - y * sa) * SS + big / 2, (x * sa + y * ca) * SS + big / 2)

    for col, sh in shapes:
        if sh[0] == 'o':
            cx, cy = tr(sh[1], sh[2])
            r = sh[3] * SS
            d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=col)
        else:
            d.polygon([tr(x, y) for x, y in sh], fill=col)
    px = img.load()
    out = [[0] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            cnt = [0, 0, 0, 0]
            for j in range(0, SS, 2):
                for i in range(0, SS, 2):
                    cnt[px[x * SS + i, y * SS + j]] += 1
            tot = sum(cnt)
            if tot - cnt[0] >= tot * 0.42:
                # favour highlights a little so thin details survive
                out[y][x] = max((1, 2, 3), key=lambda c: cnt[c] * (1.0, 1.15, 1.4)[c - 1])
    return out


def mirror(poly):
    return [(-x, y) for x, y in poly]


def to_tiles(grid):
    h, w = len(grid), len(grid[0])
    return [encode_nes_tile([r[x:x + 8] for r in grid[y:y + 8]])
            for y in range(0, h, 8) for x in range(0, w, 8)]


def pat(rows):
    return to_tiles([[0 if c == '.' else int(c) for c in r] for r in rows])


# ---------------------------------------------------------------- ships
WING = [(1, 0), (7.2, 5.4), (7.2, 7.4), (1, 5.2)]
PLAYER = [
    (1, WING), (1, mirror(WING)),
    (3, [(6, 3), (7.4, 3), (7.4, 7.4), (6, 7.4)]), (3, [(-6, 3), (-7.4, 3), (-7.4, 7.4), (-6, 7.4)]),
    (2, [(0, -8), (2.6, -1), (2.6, 6), (-2.6, 6), (-2.6, -1)]),
    (3, [(0, -8), (1.2, -4), (1.2, 1), (-1.2, 1), (-1.2, -4)]),
    (1, ('o', 0, 3.4, 1.3)),
]
PRONG = [(2.6, -5), (3.2, -15.8), (5.6, -15.8), (9.6, -4), (9, 2)]
PRONG_HI = [(4.2, -15), (5.4, -15), (8.2, -4), (6.6, -3)]
POD = [(9, -2), (15, -1), (15.4, 6), (12.4, 11), (9, 10)]
POD_HI = [(13, -.6), (14.8, -.2), (14.8, 6), (13, 8)]
ENEMY = [
    (1, POD), (1, mirror(POD)), (3, POD_HI), (3, mirror(POD_HI)),
    (2, PRONG), (2, mirror(PRONG)), (3, PRONG_HI), (3, mirror(PRONG_HI)),
    (2, [(0, -9), (8, -4), (11, 4), (10, 12), (6, 15.5), (-6, 15.5), (-10, 12), (-11, 4), (-8, -4)]),
    (1, [(0, -6.6), (6, -2.4), (8.6, 4), (7.8, 10.6), (5, 13.2), (-5, 13.2), (-7.8, 10.6), (-8.6, 4), (-6, -2.4)]),
    (2, [(-1.4, -6), (1.4, -6), (1.4, 13), (-1.4, 13)]),
    (2, ('o', 0, 2, 5.2)), (1, ('o', 0, 2, 3.8)), (3, ('o', 0, 2, 2.4)),
    (3, [(3, 11.4), (6.4, 11.4), (6, 15.5), (3.4, 15.5)]), (3, [(-3, 11.4), (-6.4, 11.4), (-6, 15.5), (-3.4, 15.5)]),
]
BOLT = [(2, [(-1.5, -3.8), (1.5, -3.8), (1.5, 3.8), (-1.5, 3.8)]), (3, [(-0.9, -3.8), (0.9, -3.8), (0.9, 1.5), (-0.9, 1.5)])]
LANCE = [(1, [(-2.4, -4.6), (2.4, -4.6), (2.4, 4.6), (-2.4, 4.6)]), (3, [(-1.3, -5), (1.3, -5), (1.3, 5), (-1.3, 5)])]
MISSILE = [(1, [(-3.4, 3.8), (0, -1), (3.4, 3.8)]), (2, [(-1.5, -2.5), (0, -4), (1.5, -2.5), (1.5, 2.6), (-1.5, 2.6)]),
           (3, [(-1.2, -2), (0, -4), (1.2, -2)])]


def quarter(fn):
    """Build the top-left 8x8 quarter of a 4-way symmetric 16x16 sprite; fn(dx, dy) -> colour."""
    return encode_nes_tile([[fn(x - 7.5, y - 7.5) for x in range(8)] for y in range(8)])


def build_sprites():
    tiles, ids = [], {}

    def add(name, ts):
        ids[name] = len(tiles)
        tiles.extend(ts)

    steps = [0, 22.5, 45, 67.5, 90]
    add("T_PLAYER", [t for a in steps for t in to_tiles(render_rotated(16, a, PLAYER))])
    add("T_ENEMY", [t for a in steps for t in to_tiles(render_rotated(32, a, ENEMY))])
    add("T_BOLT", [t for a in steps for t in to_tiles(render_rotated(8, a, BOLT))])
    add("T_LANCE", [t for a in steps for t in to_tiles(render_rotated(8, a, LANCE))])
    add("T_MISSILE", [t for a in steps for t in to_tiles(render_rotated(8, a, MISSILE))])

    # Moon: cratered 16x16 sphere lit from the upper left
    craters = [(-2.5, -1.5, 2.2), (3, 2.5, 1.8), (-1, 4.5, 1.3), (2.6, -4, 1.2)]
    g = [[0] * 16 for _ in range(16)]
    for y in range(16):
        for x in range(16):
            dx, dy = x - 7.5, y - 7.5
            if dx * dx + dy * dy > 60:
                continue
            lum = (-dx * 0.6 - dy * 0.8) / 7.5
            c = 3 if lum > 0.42 else 2 if lum > -0.3 else 1
            for cx, cy, cr in craters:
                if (dx - cx) ** 2 + (dy - cy) ** 2 < cr * cr:
                    c = max(1, c - 1)
            g[y][x] = c
    add("T_MOON", to_tiles(g))

    # Plasma ball (quarter, flipped 4 ways), two pulse frames
    for i, r in enumerate((6.6, 5.4)):
        add(f"T_PLASMA{i}", [quarter(lambda dx, dy, r=r: 0 if math.hypot(dx, dy) > r else
                                     1 if math.hypot(dx, dy) > r - 1.6 else 2 if math.hypot(dx, dy) > r - 3.4 else 3)])
    add("T_SHOT", pat(["........", "..2222..", ".223322.", ".233332.", ".233332.", ".223322.", "..2222..", "........"]))
    add("T_SHARD", pat(["...22...", "...33...", "..2332..", "23333332", "23333332", "..2332..", "...33...", "...22..."]))
    # Explosion quarters: flash, fireball, ring, embers
    rnd = random.Random(8)
    n1 = [[rnd.random() for _ in range(8)] for _ in range(8)]

    def boom(r_out, r_in, hot, keep):
        def f(dx, dy):
            r = math.hypot(dx, dy) + (n1[int(dy + 7.5)][int(dx + 7.5)] - 0.5) * 2.2
            if r > r_out or r < r_in or n1[int(dx + 7.5)][int(dy + 7.5)] > keep:
                return 0
            return 3 if r < hot else 2 if r < hot + 2.4 else 1
        return quarter(f)
    add("T_BOOM", [boom(4.6, 0, 4, 1), boom(8.2, 0, 4.2, 1), boom(9.4, 3.2, 4.4, .8), boom(10.4, 6, 5, .5)])
    add("T_SPARK", pat(["3..2..3.", ".3.2.3..", "..333...", "2233322.", "..333...", ".3.2.3..", "3..2..3.", "........"]) +
                   pat(["........", ".2...2..", "........", "...1....", "........", ".2...2..", "........", "........"]))
    add("T_ORB", pat(["........", "...22...", "..2332..", ".233332.", ".233332.", "..2332..", "...22...", "........"]) +
                 pat(["........", "........", "...22...", "..2332..", "..2332..", "...22...", "........", "........"]))
    add("T_FLAME", pat(["........", "..2332..", ".233332.", ".233332.", "..2332..", "...22...", "........", "........"]) +
                   pat(["........", "........", "...32...", "..2332..", "..2332..", "...22...", "........", "........"]))

    # 16x16 weapon capsules: shared rounded frame + bold icon
    icons = {
        "spread": ["3..3..3.", "3..3..3.", ".3.3.3..", ".3.3.3..", "..333...", "..333...", "...3....", "...3...."],
        "lance":  ["...33...", "...33...", "...33...", "..3333..", "...33...", "...33...", "...33...", "...33..."],
        "seeker": ["...33...", "..3333..", "..3333..", "..3333..", "..3333..", ".333333.", "33.33.33", "3..33..3"],
        "repair": ["...33...", "...33...", "...33...", "33333333", "33333333", "...33...", "...33...", "...33..."],
        "aegis":  [".333333.", "33....33", "3......3", "3..33..3", "3..33..3", "33....33", ".33..33.", "..3333.."],
    }
    caps = []
    for ic in icons.values():
        g = [[0] * 16 for _ in range(16)]
        for y in range(16):
            for x in range(16):
                e = min(x, y, 15 - x, 15 - y)
                corner = min(x, 15 - x) + min(y, 15 - y)
                if corner < 3:
                    continue
                g[y][x] = 3 if (e == 0 or corner == 3) and (x + y) < 15 else 2 if e <= 1 or corner <= 4 else 1
        for y in range(8):
            for x in range(8):
                if ic[y][x] == '3':
                    g[y + 4][x + 4] = 3
        caps += to_tiles(g)
    add("T_CAPSULE", caps)
    assert len(tiles) <= 256, len(tiles)
    return b"".join(tiles), ids


# ---------------------------------------------------------------- planets
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def noise2(seed):
    r = random.Random(seed)
    ph = [(r.uniform(.06, .3), r.uniform(.06, .3), r.uniform(0, 6.28), r.uniform(.4, 1)) for _ in range(9)]
    return lambda x, y: sum(a * math.sin(fx * x + fy * y + p) for fx, fy, p, a in ph) / 3


def planet_grid(kind):
    g = [[0] * 64 for _ in range(64)]
    nz = noise2({"ocean": 5, "lava": 23, "hole": 1}[kind])
    for y in range(64):
        for x in range(64):
            dx, dy = x - 31.5, y - 31.5
            r = math.hypot(dx, dy)
            th = (BAYER[y & 3][x & 3] + .5) / 16
            if kind == "hole":
                # Three-phase spiral accretion disc: palette rotation makes it SPIN.
                if 12.5 <= r <= 31.5:
                    phase = (math.atan2(dy, dx) / math.tau * 6 + math.log(r) * 4.2) % 3
                    fade = 1 if r < 24 else 1 - (r - 24) / 9
                    g[y][x] = 1 + int(phase) if fade > th else 0
                continue
            if r > PLANET_R:
                continue
            z = math.sqrt(max(0, 1 - (r / PLANET_R) ** 2))
            lum = (-dx / PLANET_R * .55 - dy / PLANET_R * .55 + z * .63)
            s = 1 / (.45 + .55 * z)
            s *= 30.5 / PLANET_R                       # same features on a smaller disc
            n = nz(dx * s, dy * s)
            if kind == "ocean":
                if lum < .02:
                    c = 0 if lum < -.22 or lum + .22 < th * .24 else 1
                elif n > .28:
                    c = 2 if lum > .25 or lum > th * .3 else 1
                else:
                    c = 1
                if abs(math.sin(dy * 6.4 / PLANET_R + n * 2.2)) > .965 and lum > .3 and n < .5:
                    c = 3
                if lum > .9 and th > .55:
                    c = 3
            else:
                crack = abs(n)
                if crack < .07:
                    c = 3
                elif crack < .19:
                    c = 2
                else:
                    c = 1 if lum > .12 + th * .5 else 0
                if lum < -.25 and crack >= .07:
                    c = 0 if crack >= .13 else 1
            if c == 0 and r > PLANET_R - 1.1:
                c = 1
            g[y][x] = c
    return g


# BG tiles: $60.. = stars, HUD bars, win pips, divider; then planet tiles
BG_BASE = 0x60


def common_bg():
    t = pat(["........", "........", "...1....", "........", "........", "........", "........", "........"])
    t += pat(["........", ".....2..", "........", "........", "........", ".1......", "........", "........"])
    t += pat(["........", "...1....", "...3....", ".13331..", "...3....", "...1....", "........", "........"])
    for col in "21":                                   # HP bar (colour 2), energy bar (colour 1)
        for n in range(5):
            rows = ["........", "33333333"]
            rows += [(col * (2 * n)).ljust(8, '.')] * 4
            rows += ["33333333", "........"]
            t += pat(rows)
    t += pat(["........", "..3333..", ".3....3.", ".3....3.", ".3....3.", ".3....3.", "..3333..", "........"])
    t += pat(["...33...", "..3333..", "33333333", ".333333.", "..3333..", ".333333.", ".33..33.", "........"])
    t += pat(["........", "........", "........", "33333333", "11111111", "........", "........", "........"])
    return t


TB_STAR, TB_HP, TB_EN, TB_PIP, TB_LINE = 0x60, 0x63, 0x68, 0x6D, 0x6F


def build_arena(idx, kind):
    tiles = common_bg()
    grid = planet_grid(kind)
    nt = [[0x20] * 32 for _ in range(30)]
    uniq = {bytes(16): 0x20}
    ptiles = to_tiles(grid)
    rnd = random.Random(77 + idx * 13)
    for row in range(5, 29):
        if row in (9, 24, 25):                         # reserved banner / hint rows
            continue
        for col in range(32):
            v = rnd.random()
            if v < .085:
                nt[row][col] = TB_STAR + (0 if v < .045 else 1 if v < .074 else 2)
    for i, t in enumerate(ptiles):
        if t not in uniq:
            uniq[t] = BG_BASE + len(tiles)
            tiles.append(t)
        r, c = 13 + i // 8, 12 + i % 8
        if t != bytes(16) or (kind == "hole" and 1 <= i // 8 <= 6):
            nt[r][c] = uniq[t]

    def text(r, c, s):
        for i, ch in enumerate(s):
            nt[r][c + i] = ord(ch)
    text(1, 1, "KAEL")
    text(1, 12, f"ROUND {idx + 1}")
    text(1, 26, "KRAAL")
    nt[4] = [TB_LINE] * 32

    attr = bytearray(64)

    def setq(r, c, pal):                               # r,c in tiles
        s = ((r >> 1) & 1) * 4 + ((c >> 1) & 1) * 2
        o = (r >> 2) * 8 + (c >> 2)
        attr[o] = attr[o] & ~(3 << s) | (pal << s)
    for c in range(32):
        setq(2, c, 2 if c < 16 else 3)
    for r in range(12, 22):
        for c in range(12, 20):
            setq(r, c, 1)
    assert BG_BASE + len(tiles) <= 256
    return b"".join(tiles), bytes(b for r in nt for b in r) + bytes(attr), grid


# ---------------------------------------------------------------- tables
def sin16(a):
    return math.sin(a * math.tau / 16)


def fmt(label, data):
    out = [f"{label}:"]
    for i in range(0, len(data), 16):
        out.append("    .byte " + ",".join(f"${b & 255:02X}" for b in data[i:i + 16]))
    return "\n".join(out) + "\n"


# name -> pixels/frame. Order = SPD_* id.
SPEEDS = [
    ("PLAYER", 2.25), ("ENEMY", 1.0), ("BOOST", 2.5), ("BOUNCE", 1.75), ("PULSE", 3.75), ("SPREAD", 3.25),
    ("LANCE", 5.5), ("SEEKER", 2.75), ("GATLING", 2.25), ("PLASMA", 2.75), ("MISSILE", 1.6), ("SHARD", 1.75),
]
# gravity (1/256 px/frame^2) by 16px distance band 0..5, per arena
GRAVITY = [[12, 12, 11, 8, 5, 3], [15, 15, 13, 9, 6, 4], [26, 22, 17, 12, 8, 6]]
MOON_G = 7


def build_tables(ids):
    s = "; Generated by tools/starduel_art.py - do not edit\n"
    for k, v in ids.items():
        s += f"{k} = ${v:02X}\n"
    s += f"TB_HP = ${TB_HP:02X}\nTB_EN = ${TB_EN:02X}\nTB_PIP = ${TB_PIP:02X}\n"
    s += f"WORLD_TOP = {WORLD_TOP}\nWORLD_H = {WORLD_H}\nPLANET_X = {PLANET_X}\nPLANET_Y = {PLANET_Y}\n"
    for i, (n, _) in enumerate(SPEEDS):
        s += f"SPD_{n} = {i * 16}\n"
    vals = [round(v * sin16(a) * 256) for _, v in SPEEDS for a in range(16)]
    s += fmt("sd_spd_lo", [v & 255 for v in vals]) + fmt("sd_spd_hi", [(v >> 8) & 255 for v in vals])
    # Gravity: 96 bytes per arena = 6 distance bands * 16 angles, read through a pointer.
    # Ships use sd_grav every frame; bullets use sd_grav4 (*4) every 4th frame.
    rows = [g for arena in GRAVITY for g in arena]
    s += fmt("sd_grav", [round(g * sin16(a)) for g in rows for a in range(16)])
    s += fmt("sd_grav4", [round(g * 4 * sin16(a)) for g in rows for a in range(16)])
    s += fmt("sd_moong", [round(MOON_G * sin16(a)) for a in range(16)])
    # Ring / nozzle offsets, 16 steps
    for name, r in (("sd_ring_s", 13), ("sd_ring_l", 23), ("sd_nose", 17), ("sd_tail_s", 9), ("sd_tail_l", 18)):
        s += fmt(name, [round(r * sin16(a)) for a in range(16)])
    s += fmt("sd_orb_x", [round(PLANET_X + 88 * math.cos(i * math.tau / 256)) for i in range(256)])
    s += fmt("sd_orb_y", [round(PLANET_Y + 64 * math.sin(i * math.tau / 256)) for i in range(256)])
    return s


# ---------------------------------------------------------------- output
PREVIEW = {0: (0, 0, 0), 1: (150, 40, 20), 2: (230, 110, 40), 3: (255, 230, 190)}


def preview(grids, path, scale=4):
    w = sum(len(g[0]) + 4 for g in grids)
    h = max(len(g) for g in grids)
    im = Image.new("RGB", (w, h), (40, 40, 60))
    ox = 0
    for g in grids:
        for y, r in enumerate(g):
            for x, c in enumerate(r):
                im.putpixel((ox + x, y), PREVIEW[c])
        ox += len(g[0]) + 4
    im.resize((w * scale, h * scale), Image.NEAREST).save(path)


def emit_starduel():
    spr, ids = build_sprites()
    total = 0
    with open("gen/starduel_chr.inc", "w") as f:
        d = rle_encode(spr)
        total += len(d)
        f.write(fmt("sd_spr_rle", d))
        planets = []
        for i, kind in enumerate(("ocean", "lava", "hole")):
            chr_, nt, g = build_arena(i, kind)
            planets.append(g)
            for lab, data in ((f"sd_bg{i}_rle", rle_encode(chr_)), (f"sd_nt{i}_rle", rle_encode(nt))):
                total += len(data)
                f.write(fmt(lab, data))
    with open("gen/starduel_tables.inc", "w") as f:
        f.write(build_tables(ids))
    ang = [i * 22.5 for i in range(5)]
    preview([render_rotated(16, a, PLAYER) for a in ang] + [render_rotated(32, a, ENEMY) for a in ang],
            "gen/previews/starduel_ships.png")
    preview(planets, "gen/previews/starduel_planets.png")
    print(f"  Boss 8 Star Duel        : {len(spr) // 16} sprite tiles | 3 arenas | {total}B in BANK20")


if __name__ == "__main__":
    emit_starduel()
