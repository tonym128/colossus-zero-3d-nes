#!/usr/bin/env python3
"""
COLOSSUS ZERO — NES Manga Artwork & Tile Quantizer
Generates razor-sharp 4-color NES manga panels with 8x8 periodic halftones,
clean attribute alignment, and importance-weighted tile deduplication
(preserving every pixel of focal characters, logos, and eyes!).
"""
import math
from PIL import Image, ImageDraw

NES_RGB = {
    0x0F: (0, 0, 0),       0x00: (102, 102, 102), 0x10: (173, 173, 173), 0x20: (255, 255, 255),
    0x30: (255, 255, 255), 0x01: (0, 42, 136),    0x11: (21, 95, 217),   0x21: (100, 176, 255), 0x31: (192, 223, 255),
    0x02: (20, 18, 167),   0x12: (66, 64, 255),   0x22: (146, 144, 255), 0x32: (211, 210, 255),
    0x03: (59, 0, 164),    0x13: (117, 39, 254),  0x23: (198, 118, 255), 0x33: (232, 200, 255),
    0x04: (92, 0, 126),    0x14: (160, 26, 204),  0x24: (243, 106, 255), 0x34: (251, 194, 255),
    0x05: (110, 0, 64),    0x15: (183, 30, 123),  0x25: (254, 110, 204), 0x35: (254, 196, 234),
    0x06: (108, 6, 0),     0x16: (181, 49, 32),   0x26: (254, 129, 112), 0x36: (254, 204, 197),
    0x07: (86, 29, 0),     0x17: (153, 78, 0),    0x27: (234, 158, 34),  0x37: (247, 216, 165),
    0x08: (51, 53, 0),     0x18: (107, 109, 0),   0x28: (188, 190, 0),   0x38: (228, 229, 148),
    0x09: (11, 72, 0),     0x19: (56, 135, 0),    0x29: (136, 216, 0),   0x39: (207, 239, 150),
    0x0A: (0, 82, 0),      0x1A: (12, 147, 0),    0x2A: (92, 228, 48),   0x3A: (189, 244, 171),
    0x0B: (0, 79, 8),      0x1B: (0, 143, 50),    0x2B: (69, 224, 130),  0x3B: (179, 243, 204),
    0x0C: (0, 64, 77),     0x1C: (0, 124, 141),   0x2C: (72, 205, 222),  0x3C: (181, 235, 242),
}


def rle_encode(data: bytes) -> bytes:
    """Fast 6502 RLE:
    0x00            = end of stream
    0x01..0x7F (n)  = copy next n literal bytes
    0x80..0xFF      = repeat next byte (code & 0x7F) + 2 times (2..129)
    """
    out = bytearray()
    i = 0
    n = len(data)
    while i < n:
        run = 1
        while i + run < n and data[i + run] == data[i] and run < 129:
            run += 1
        if run >= 3:
            out.append(0x80 | (run - 2))
            out.append(data[i])
            i += run
        else:
            lit_start = i
            lit_len = 0
            while i < n and lit_len < 127:
                r = 1
                while i + r < n and data[i + r] == data[i] and r < 4:
                    r += 1
                if r >= 3 and lit_len > 0:
                    break
                i += 1
                lit_len += 1
            out.append(lit_len)
            out.extend(data[lit_start:lit_start + lit_len])
    out.append(0x00)
    return bytes(out)


def encode_nes_tile(px_8x8) -> bytes:
    p0 = bytearray(8)
    p1 = bytearray(8)
    for y in range(8):
        b0 = b1 = 0
        row = px_8x8[y]
        for x in range(8):
            c = row[x] & 3
            b0 = (b0 << 1) | (c & 1)
            b1 = (b1 << 1) | ((c >> 1) & 1)
        p0[y] = b0
        p1[y] = b1
    return bytes(p0) + bytes(p1)


def _tile_dist(a, b):
    diff = 0
    for y in range(8):
        ra = a[y]
        rb = b[y]
        for x in range(8):
            d = ra[x] - rb[x]
            if d:
                diff += 1 + (2 if abs(d) >= 2 else 0)
    return diff


def quantize_panel(idx_img, attr_grid, bg_palettes, tile_base=0x60, max_tiles=160, important_box=None):
    """
    Quantize 256xH indexed image into <= max_tiles unique 8x8 tiles.
    Tiles inside important_box (tx0, ty0, tx1, ty1) get high priority so logos/faces stay crystal clear.
    """
    w, h = idx_img.size
    assert w == 256 and h % 8 == 0
    tw, th = 32, h // 8
    px = idx_img.load()

    raw_tiles = []
    tile_prio = []
    for ty in range(th):
        for tx in range(tw):
            t = [[px[tx * 8 + x, ty * 8 + y] & 3 for x in range(8)] for y in range(8)]
            raw_tiles.append(t)
            prio = 1
            if important_box:
                for (x0, y0, x1, y1) in important_box:
                    if x0 <= tx <= x1 and y0 <= ty <= y1:
                        prio = 200
            tile_prio.append(prio)

    exact_map = {}
    unique = []
    weights = []
    nt = []
    for idx, t in enumerate(raw_tiles):
        key = tuple(tuple(r) for r in t)
        if key not in exact_map:
            exact_map[key] = len(unique)
            unique.append(t)
            weights.append(tile_prio[idx])
        else:
            weights[exact_map[key]] += tile_prio[idx]
        nt.append(exact_map[key])

    if len(unique) > max_tiles:
        order = sorted(range(len(unique)), key=lambda k: -weights[k])
        kept_ids = order[:max_tiles]
        remap = {}
        new_unique = [unique[k] for k in kept_ids]
        for new_i, old_i in enumerate(kept_ids):
            remap[old_i] = new_i
        for old_i in order[max_tiles:]:
            t = unique[old_i]
            best_j = 0
            best_d = 99999
            for j, kt in enumerate(new_unique):
                d = _tile_dist(t, kt)
                if d < best_d:
                    best_d = d
                    best_j = j
            remap[old_i] = best_j
        unique = new_unique
        nt = [remap[i] for i in nt]

    chr_bytes = b"".join(encode_nes_tile(t) for t in unique)
    nt_bytes = bytes(tile_base + i for i in nt)

    attr_rows = (th + 3) // 4
    attrs = bytearray()
    for ay in range(attr_rows):
        for ax in range(8):
            def get_a(bx, by):
                if by < len(attr_grid) and bx < len(attr_grid[0]):
                    return attr_grid[by][bx] & 3
                return 0
            tl = get_a(ax * 2, ay * 2)
            tr = get_a(ax * 2 + 1, ay * 2)
            bl = get_a(ax * 2, ay * 2 + 1)
            br = get_a(ax * 2 + 1, ay * 2 + 1)
            attrs.append(tl | (tr << 2) | (bl << 4) | (br << 6))

    prev = Image.new("RGB", (w, h))
    pp = prev.load()
    for ty in range(th):
        for tx in range(tw):
            tile_idx = nt[ty * tw + tx]
            t = unique[tile_idx]
            pal_i = attr_grid[min(ty // 2, len(attr_grid) - 1)][min(tx // 2, len(attr_grid[0]) - 1)]
            pal = bg_palettes[pal_i]
            for y in range(8):
                for x in range(8):
                    nes_c = pal[t[y][x]]
                    pp[tx * 8 + x, ty * 8 + y] = NES_RGB.get(nes_c, (255, 0, 255))

    return {
        "tile_count": len(unique),
        "chr": chr_bytes,
        "nt": nt_bytes,
        "attr": bytes(attrs),
        "palettes": bg_palettes,
        "preview": prev,
        "width_tiles": tw,
        "height_tiles": th,
    }


def draw_panel_frame(d, W, H):
    d.rectangle((0, 0, W - 1, H - 1), outline=0, width=4)
    d.rectangle((4, 4, W - 5, H - 5), outline=3, width=2)


def draw_tile_aligned_halftone(img, x0, y0, x1, y1, mode, col):
    """8x8 periodic manga screen-tone so large sky areas only cost 1-2 tiles!"""
    for y in range(y0, y1):
        for x in range(x0, x1):
            if mode == "sparse":
                if (x & 3) == 0 and (y & 3) == ((x >> 1) & 3):
                    img.putpixel((x, y), col)
            elif mode == "med":
                if ((x + y) & 1) == 0 and ((y & 1) == 0):
                    img.putpixel((x, y), col)
            elif mode == "checker":
                if ((x + y) & 1) == 0:
                    img.putpixel((x, y), col)
            elif mode == "hlines":
                if (y & 3) == 0:
                    img.putpixel((x, y), col)


def make_panel_intro1():
    """INTRO PANEL 1: The Eight Pillars standing watch over twilight Vespera."""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)

    # Periodic twilight sky bands (super clean, only 4 unique sky tiles!)
    draw_tile_aligned_halftone(img, 8, 8, 248, 32, "sparse", 1)
    draw_tile_aligned_halftone(img, 8, 32, 248, 56, "checker", 1)
    d.rectangle((8, 56, 247, 79), fill=1)
    draw_tile_aligned_halftone(img, 8, 64, 248, 80, "checker", 2)
    d.rectangle((8, 80, 247, 96), fill=2)

    # Crescent Moon (top-right, cleanly inside attribute block)
    d.ellipse((182, 12, 214, 44), fill=3, outline=2)
    d.ellipse((191, 10, 220, 39), fill=0)

    # Distant Mountain Ridge
    d.polygon([(8,104),(44,74),(80,92),(128,70),(176,90),(216,74),(248,96),(248,120),(8,120)], fill=1)

    # Left Pillar: Armored Wyrm Spire
    d.polygon([(26,118),(34,62),(46,42),(58,54),(66,118)], fill=0, outline=2)
    d.rectangle((42, 50, 50, 54), fill=3)
    d.line((36, 68, 56, 68), fill=2)
    d.line((34, 84, 58, 84), fill=2)

    # Center Hero Pillar: Winged Seraph Titan
    d.polygon([(112,118),(118,52),(128,34),(138,52),(144,118)], fill=0, outline=3)
    d.polygon([(118,56),(78,34),(92,62),(114,76)], fill=0, outline=2)
    d.polygon([(138,56),(178,34),(164,62),(142,76)], fill=0, outline=2)
    d.line((88,42,112,64), fill=3)
    d.line((168,42,144,64), fill=3)
    d.rectangle((124, 45, 132, 48), fill=3)
    d.ellipse((122, 66, 134, 78), fill=3, outline=2)

    # Right Pillar: Living Ziggurat Golem
    d.polygon([(188,118),(194,76),(202,76),(206,56),(224,56),(228,76),(236,76),(242,118)], fill=0, outline=2)
    d.rectangle((210, 62, 220, 66), fill=3)
    d.line((198, 86, 232, 86), fill=2)
    d.line((194, 98, 236, 98), fill=2)

    # Foreground dark ruins
    d.polygon([(8,120),(8,104),(64,110),(128,102),(196,112),(248,100),(248,120)], fill=0, outline=2)
    draw_panel_frame(d, W, H)

    # Use cohesive twilight palettes so attribute edges blend seamlessly!
    pals = [
        [0x0F, 0x0C, 0x2C, 0x30],  # teal twilight
        [0x0F, 0x0C, 0x2C, 0x37],  # warm golden moon/core on SAME teal sky!
        [0x0F, 0x0B, 0x1B, 0x30],  # deep emerald foreground
        [0x0F, 0x00, 0x10, 0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(8):
        for bx in range(16):
            if (6 <= bx <= 9 and 1 <= by <= 5) or (bx >= 11 and by <= 3):
                attr[by][bx] = 1
            elif by >= 6:
                attr[by][bx] = 2
    return quantize_panel(img, attr, pals, important_box=[(9,2,22,12),(22,1,27,5)])


def make_panel_intro2():
    """INTRO PANEL 2: The Null Signal! Monolith Crown descending + 3 fierce anime eyes."""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)

    # TOP HALF (y=6..63): Horizontal speedlines (tile-efficient!) + Monolith Crown + Lightning
    draw_tile_aligned_halftone(img, 8, 8, 248, 62, "hlines", 1)
    # Monolith Crown stabbing down
    d.polygon([(128,60),(104,6),(152,6)], fill=0, outline=3)
    d.polygon([(128,52),(114,8),(142,8)], fill=1, outline=2)
    d.polygon([(128,38),(121,12),(135,12)], fill=3)
    d.polygon([(104,16),(82,6),(98,36)], fill=0, outline=2)
    d.polygon([(152,16),(174,6),(158,36)], fill=0, outline=2)
    # Lightning bolts
    d.line([(112,40),(84,26),(68,46),(38,32),(16,52)], fill=3, width=2)
    d.line([(144,40),(172,26),(188,46),(218,32),(240,52)], fill=3, width=2)

    # Crisp horizontal manga gutter (aligned to y=64..71!)
    d.rectangle((0, 64, 255, 71), fill=0)
    d.line((4, 65, 251, 65), fill=3)
    d.line((4, 70, 251, 70), fill=3)

    # BOTTOM HALF (y=72..121): 3 Razor-Sharp Anime Eye Panels (aligned cleanly to 16px attr columns!)
    # Left (x=8..79, cols 0..4): KAIJU SLIT-EYE
    d.rectangle((8, 72, 79, 121), fill=1, outline=3)
    d.polygon([(16,96),(44,80),(72,96),(44,112)], fill=3, outline=0)
    d.polygon([(24,96),(44,85),(64,96),(44,107)], fill=2, outline=0)
    d.polygon([(44,82),(48,96),(44,110),(40,96)], fill=0)
    d.line((14,82,36,88), fill=0, width=2)
    d.line((74,82,52,88), fill=0, width=2)

    # Center (x=88..167, cols 5..10): MECH OPTICAL SENSOR
    d.rectangle((88, 72, 167, 121), fill=0, outline=3)
    d.polygon([(96,84),(159,84),(153,110),(102,110)], fill=1, outline=2)
    d.ellipse((114, 85, 142, 109), fill=2, outline=3)
    d.ellipse((122, 91, 134, 103), fill=3, outline=0)
    d.line((98,97,114,97), fill=3)
    d.line((142,97,157,97), fill=3)

    # Right (x=176..247, cols 11..15): ALIEN WARLORD VISOR
    d.rectangle((176, 72, 247, 121), fill=1, outline=3)
    d.polygon([(182,82),(241,82),(233,104),(212,114),(190,104)], fill=0, outline=2)
    d.polygon([(188,90),(212,98),(235,90),(231,100),(212,107),(192,100)], fill=3)
    d.line((212,76,212,116), fill=2)

    draw_panel_frame(d, W, H)

    pals = [
        [0x0F, 0x05, 0x16, 0x30],
        [0x0F, 0x09, 0x2A, 0x30],
        [0x0F, 0x07, 0x27, 0x30],
        [0x0F, 0x04, 0x15, 0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(4, 8):
        for bx in range(16):
            if bx <= 4: attr[by][bx] = 1
            elif bx <= 10: attr[by][bx] = 2
            else: attr[by][bx] = 3
    return quantize_panel(img, attr, pals, important_box=[(1,9,30,14),(12,1,19,7)])


def make_panel_intro3():
    """INTRO PANEL 3: Landfall! Left: Aegis Strider Mech; Right: Sharp Anime Kael Close-Up."""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)

    # LEFT HALF (x=8..123): Periodic halftone + Aegis Strider Mech
    draw_tile_aligned_halftone(img, 8, 8, 123, 120, "sparse", 1)
    # Legs
    d.polygon([(30,120),(38,88),(56,88),(52,120)], fill=1, outline=3)
    d.polygon([(74,120),(70,88),(88,88),(96,120)], fill=1, outline=3)
    # Torso & Visor
    d.polygon([(34,42),(92,42),(86,88),(40,88)], fill=2, outline=3)
    d.rectangle((44, 52, 82, 68), fill=0, outline=3)
    d.rectangle((48, 56, 78, 63), fill=3)
    d.line((52, 59, 74, 59), fill=2)
    # Shoulder Cannons
    d.rectangle((16, 38, 36, 74), fill=1, outline=3)
    d.rectangle((22, 22, 32, 40), fill=2, outline=3)
    d.rectangle((90, 38, 110, 74), fill=1, outline=3)
    d.rectangle((94, 22, 104, 40), fill=2, outline=3)
    # Head & Antenna
    d.polygon([(52,42),(56,28),(70,28),(74,42)], fill=2, outline=3)
    d.line((70, 28, 78, 14), fill=3, width=2)

    # Crisp vertical manga divider aligned at x=124..131 (exact 16px attr boundary!)
    d.rectangle((124, 4, 131, 123), fill=0)
    d.line((124, 4, 124, 123), fill=3)
    d.line((131, 4, 131, 123), fill=3)

    # RIGHT HALF (x=132..247): Clean Anime Portrait of Pilot Kael Vance!
    draw_tile_aligned_halftone(img, 132, 8, 248, 120, "hlines", 1)
    # Ranger Helmet dome
    d.ellipse((150, 12, 234, 96), fill=1, outline=3)
    d.polygon([(184,12),(200,12),(196,34),(188,34)], fill=2, outline=3)  # helmet crest
    # Chin/Jaw (tapered anime face, color 3 skin)
    d.polygon([(160,48),(224,48),(222,82),(204,104),(180,104),(162,82)], fill=3, outline=0)
    # Cheekbone shadow & Helmet ear-guards
    d.polygon([(152,52),(162,52),(162,92),(154,84)], fill=1, outline=0)
    d.polygon([(222,52),(232,52),(230,84),(222,92)], fill=1, outline=0)
    # Spiky dark anime bangs across forehead
    d.polygon([(156,42),(170,56),(178,44),(192,58),(206,44),(216,56),(228,42),(218,24),(166,24)], fill=0, outline=2)
    # Fierce Anime Eyes
    d.line((168,62,186,65), fill=0, width=2)  # left eyebrow
    d.line((216,62,198,65), fill=0, width=2)  # right eyebrow
    d.rectangle((170, 68, 185, 76), fill=0)
    d.rectangle((174, 69, 181, 75), fill=2)
    d.rectangle((175, 70, 177, 72), fill=3)   # eye catchlight!
    d.rectangle((199, 68, 214, 76), fill=0)
    d.rectangle((203, 69, 210, 75), fill=2)
    d.rectangle((204, 70, 206, 72), fill=3)
    # Nose & determined mouth
    d.line((192,76,190,85), fill=0, width=1)
    d.line((183,93,201,91), fill=0, width=2)
    # Crimson Ranger Scarf & Shoulders
    d.polygon([(140,102),(244,102),(246,122),(136,122)], fill=2, outline=0)
    d.line((148,110,236,115), fill=3, width=2)

    draw_panel_frame(d, W, H)

    pals = [
        [0x0F, 0x01, 0x21, 0x30],  # Aegis Strider blue-steel
        [0x0F, 0x07, 0x16, 0x37],  # Kael bronze/red scarf/warm skin
        [0x0F, 0x0C, 0x2C, 0x30],
        [0x0F, 0x00, 0x10, 0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(8):
        for bx in range(8, 16):
            attr[by][bx] = 1
    return quantize_panel(img, attr, pals, important_box=[(18,2,29,14),(2,2,14,14)])


def make_panel_title():
    """TITLE SCREEN HERO ART (256x144): Razor-sharp chrome COLOSSUS ZERO logo + Monolith Crown!"""
    W, H = 256, 144
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)

    # Stars (placed neatly on dark sky)
    for sx, sy in [(18,12),(44,20),(76,10),(212,16),(236,24),(26,124),(228,120),(52,134),(204,132)]:
        img.putpixel((sx, sy), 3)

    # Monolith Crown silhouette peaking cleanly above & below the logo
    d.polygon([(108,143),(118,30),(128,8),(138,30),(148,143)], fill=1, outline=2)
    d.polygon([(114,143),(122,34),(128,16),(134,34),(142,143)], fill=0)
    d.line((128, 18, 128, 143), fill=2)
    # Flanking outer spires
    d.polygon([(82,143),(94,104),(104,143)], fill=1, outline=2)
    d.polygon([(152,143),(162,104),(174,143)], fill=1, outline=2)

    glyphs = {
        'C': ["01110","10001","10000","10000","10000","10001","01110"],
        'O': ["01110","10001","10001","10001","10001","10001","01110"],
        'L': ["10000","10000","10000","10000","10000","10000","11111"],
        'S': ["01111","10000","10000","01110","00001","00001","11110"],
        'U': ["10001","10001","10001","10001","10001","10001","01110"],
        'Z': ["11111","00001","00010","00100","01000","10000","11111"],
        'E': ["11111","10000","10000","11110","10000","10000","11111"],
        'R': ["11110","10001","10001","11110","10100","10010","10001"],
    }

    def draw_logo_word(word, x0, y0, sx, sy, gap):
        cx = x0
        for ch in word:
            g = glyphs[ch]
            # Clear dark halo behind letters so every stroke pops crisply!
            d.rectangle((cx - 2, y0 - 2, cx + 5*sx + 3, y0 + 7*sy + 3), fill=0)
            for ry, row in enumerate(g):
                col = 3 if ry <= 1 else (2 if ry <= 4 else 1)
                for rx, bit in enumerate(row):
                    if bit == '1':
                        d.rectangle((cx + rx*sx, y0 + ry*sy, cx + (rx+1)*sx - 1, y0 + (ry+1)*sy - 1), fill=col)
            cx += 5 * sx + gap

    # Cleanly aligned to 8px rows: COLOSSUS at y=32..66, Slash at y=72..75, ZERO at y=80..114
    draw_logo_word("COLOSSUS", 16, 32, 5, 5, 3)
    d.polygon([(20,72),(236,72),(228,76),(28,76)], fill=3)
    draw_logo_word("ZERO", 56, 80, 6, 5, 8)

    pals = [
        [0x0F, 0x01, 0x21, 0x30],  # chrome steel blue for COLOSSUS
        [0x0F, 0x06, 0x16, 0x27],  # fiery crimson/gold for ZERO
        [0x0F, 0x04, 0x14, 0x30],  # violet monolith & stars
        [0x0F, 0x0C, 0x2C, 0x30],
    ]
    attr = [[2]*16 for _ in range(9)]
    for by in range(2, 5):
        for bx in range(16):
            attr[by][bx] = 0
    for by in range(5, 8):
        for bx in range(3, 13):
            attr[by][bx] = 1
    return quantize_panel(img, attr, pals, important_box=[(1,4,30,14)])


def make_panel_vs_ferromaw():
    """BOSS 1 MANGA CUT-IN: VS. FERRO-MAW! Giant rotary-drill wyrm vs. Kael on foot."""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)

    # Clean horizontal manga rush lines (saves dozens of tiles!)
    draw_tile_aligned_halftone(img, 8, 8, 248, 120, "hlines", 1)

    # Segmented armored quarry-wyrm body coiling from top-right
    for k in range(3):
        ox = 206 - k * 24
        oy = 26 + k * 11
        d.ellipse((ox-32, oy-26, ox+32, oy+26), fill=1, outline=3)
        d.arc((ox-24, oy-18, ox+24, oy+18), 195, 345, fill=2, width=2)

    # Colossal Armored Jaw & Crimson Eye Visor
    d.polygon([(120,30),(188,20),(204,68),(168,94),(112,74)], fill=2, outline=3)
    d.polygon([(134,40),(168,36),(164,52),(132,54)], fill=0, outline=3)
    d.rectangle((138, 42, 150, 48), fill=3)
    d.rectangle((154, 40, 163, 46), fill=3)
    # Giant Spinning Rotary Drill Snout
    d.polygon([(114,42),(54,68),(118,84)], fill=3, outline=0)
    d.line((102,48,108,80), fill=0, width=3)
    d.line((86,55,92,76), fill=0, width=3)
    d.line((70,62,74,72), fill=0, width=2)

    # Bold lower-left panel cut-in for Kael (aligned nicely to attr blocks x=0..95, y=80..127)
    d.rectangle((6, 80, 95, 121), fill=0, outline=3)
    # Kael crouching on foot aiming Pulse Carbine upward!
    d.ellipse((24, 86, 42, 102), fill=2, outline=3)  # helmet
    d.rectangle((32, 91, 41, 95), fill=3)            # glowing visor
    d.polygon([(16,102),(46,102),(50,120),(14,120)], fill=1, outline=3)
    d.polygon([(40,104),(76,92),(78,98),(42,110)], fill=3, outline=0)  # carbine
    d.ellipse((74, 88, 86, 100), fill=3)  # muzzle flash!

    draw_panel_frame(d, W, H)

    pals = [
        [0x0F, 0x06, 0x17, 0x27],  # Rust Canyon / Ferro-Maw bronze-gold
        [0x0F, 0x01, 0x21, 0x30],  # Kael blue-steel cut-in
        [0x0F, 0x05, 0x16, 0x30],  # Crimson glowing optical sensors
        [0x0F, 0x00, 0x10, 0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(5, 8):
        for bx in range(0, 6):
            attr[by][bx] = 1
    for by in range(2, 4):
        for bx in range(8, 11):
            attr[by][bx] = 2
    return quantize_panel(img, attr, pals, important_box=[(6,3,25,11),(1,10,11,15)])


def make_panel_win_ferromaw():
    """BOSS 1 VICTORY AFTERMATH: Bittersweet Shadow-of-the-Colossus manga panel!
    Sunbeams break over silent Ferro-Maw wreckage as Kael holds up the glowing MAG-CLAW Core."""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)

    # Golden dawn halftone sky (healed Rust Canyon!)
    draw_tile_aligned_halftone(img, 8, 8, 248, 48, "sparse", 1)
    draw_tile_aligned_halftone(img, 8, 48, 248, 80, "checker", 2)
    d.rectangle((8, 80, 247, 120), fill=1)

    # Rising Sun behind canyon cliffs
    d.ellipse((156, 18, 212, 74), fill=3, outline=2)

    # Distant quiet wreckage of Ferro-Maw resting in the canyon
    d.polygon([(120,116),(144,82),(188,78),(224,96),(244,116)], fill=0, outline=2)
    d.polygon([(144,82),(114,96),(146,104)], fill=0, outline=3)  # silent broken drill
    d.line((170,84,182,108), fill=1, width=2)
    d.line((198,86,208,110), fill=1, width=2)

    # Foreground cliff + Kael heroic silhouette holding up glowing MAG-CLAW crystal!
    d.polygon([(8,120),(8,92),(102,102),(118,120)], fill=0, outline=2)
    # Kael standing proud with flowing scarf
    d.ellipse((46, 56, 62, 72), fill=2, outline=3)   # helmet
    d.rectangle((54, 61, 61, 64), fill=3)            # visor
    d.polygon([(44,72),(64,72),(68,100),(40,100)], fill=1, outline=3)  # torso
    # Flowing scarf blowing left in canyon wind
    d.polygon([(46,74),(18,68),(22,78),(46,82)], fill=3, outline=0)
    # Raised arm holding glowing MAG-CLAW Core Crystal!
    d.line((62,76,82,54), fill=3, width=4)
    d.polygon([(84,38),(94,48),(84,58),(74,48)], fill=3, outline=2)  # crystal diamond

    draw_panel_frame(d, W, H)

    pals = [
        [0x0F, 0x07, 0x27, 0x37],  # Healed golden dawn sky
        [0x0F, 0x01, 0x21, 0x30],  # Kael blue-steel silhouette
        [0x0F, 0x0C, 0x2C, 0x30],  # Glowing cyan MAG-CLAW core
        [0x0F, 0x00, 0x10, 0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(3, 8):
        for bx in range(1, 5):
            attr[by][bx] = 1
    for by in range(2, 5):
        for bx in range(4, 7):
            attr[by][bx] = 2
    return quantize_panel(img, attr, pals, important_box=[(2,4,12,14),(14,5,28,14)])


def make_panel_vs_hydrolith():
    """BOSS 2 MANGA CUT-IN: VS. HYDRO-LITH — Colossal nautilus conduit towering over flooded pipes!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    draw_tile_aligned_halftone(img, 8, 8, 248, 120, "sparse", 1)
    # Towering spiral Nautilus Shell on right
    d.ellipse((116, 10, 244, 124), fill=1, outline=3)
    d.ellipse((142, 26, 224, 104), fill=0, outline=2)
    d.ellipse((166, 44, 206, 84), fill=2, outline=3)
    # Glowing bio-eye opening out of shell
    d.polygon([(94,68),(136,52),(144,82),(102,94)], fill=0, outline=3)
    d.ellipse((112, 60, 134, 80), fill=3, outline=2)
    d.rectangle((120, 64, 126, 76), fill=0)
    # Industrial Steam Pipes on left
    d.rectangle((14, 16, 30, 118), fill=2, outline=3)
    d.rectangle((30, 48, 84, 62), fill=2, outline=3)
    d.rectangle((30, 84, 76, 98), fill=1, outline=3)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x0C,0x2C,0x30], [0x0F,0x01,0x21,0x30],
        [0x0F,0x09,0x2A,0x30], [0x0F,0x00,0x10,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(3, 6):
        for bx in range(6, 10): attr[by][bx] = 2
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(6,3,18,12)])


def make_panel_vs_monolithk():
    """BOSS 3 MANGA CUT-IN: VS. MONOLITH-K — Towering volcanic ziggurat radiating Prism Orbs!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    draw_tile_aligned_halftone(img, 8, 8, 248, 120, "hlines", 1)
    # Giant stepped Obsidian Ziggurat Golem
    d.polygon([(56,122),(68,68),(88,68),(96,24),(160,24),(168,68),(188,68),(200,122)], fill=1, outline=3)
    # Blazing furnace crown & angry magma eyes
    d.rectangle((106, 36, 150, 52), fill=0, outline=3)
    d.rectangle((112, 40, 124, 48), fill=3)
    d.rectangle((132, 40, 144, 48), fill=3)
    # Glowing Puzzle-Pop Prism Orbs clustering around the golem!
    for ox, oy in [(24,26),(42,26),(33,42),(22,58), (212,26),(194,42),(212,42),(204,58)]:
        d.ellipse((ox, oy, ox+16, oy+16), fill=2, outline=3)
        d.ellipse((ox+4, oy+4, ox+8, oy+8), fill=3)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x06,0x16,0x27], [0x0F,0x07,0x27,0x37],
        [0x0F,0x00,0x10,0x30], [0x0F,0x0C,0x2C,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(1, 5):
        for bx in range(6, 10): attr[by][bx] = 1
    for by in range(1, 5):
        for bx in range(1, 4): attr[by][bx] = 3
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(6,2,20,12)])


def make_panel_vs_chitinveil():
    """BOSS 4 MANGA CUT-IN: VS. CHITIN-VEIL — Colossal Moth-Mantis behind geometric silk veil!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    draw_tile_aligned_halftone(img, 8, 8, 248, 120, "checker", 1)
    # Huge sweeping moth wings
    d.polygon([(128,62),(16,18),(28,108),(128,88)], fill=0, outline=3)
    d.polygon([(128,62),(240,18),(228,108),(128,88)], fill=0, outline=3)
    # Wing eye-spots
    d.ellipse((46, 44, 82, 80), fill=2, outline=3)
    d.ellipse((174, 44, 210, 80), fill=2, outline=3)
    # Central Thorax & glowing compound eyes
    d.ellipse((104, 26, 152, 104), fill=1, outline=3)
    d.ellipse((110, 42, 126, 58), fill=3)
    d.ellipse((130, 42, 146, 58), fill=3)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x04,0x24,0x30], [0x0F,0x09,0x2A,0x30],
        [0x0F,0x03,0x14,0x30], [0x0F,0x00,0x10,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(2, 6):
        for bx in range(6, 10): attr[by][bx] = 1
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(6,2,24,12)])


def make_panel_vs_vexosiris():
    """BOSS 5 MANGA CUT-IN: VS. VEX-OSIRIS — Crystalline Pharaoh-Warlord behind prism mirrors!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    draw_tile_aligned_halftone(img, 8, 8, 248, 120, "sparse", 1)
    # Crystalline Pharaoh Nemes Hood & Floating Crown
    d.polygon([(128,12),(68,68),(86,120),(170,120),(188,68)], fill=1, outline=3)
    d.polygon([(128,24),(98,64),(128,104),(158,64)], fill=0, outline=2)
    # Sniper Optical Eye + Laser Sight Line
    d.polygon([(108,64),(128,52),(148,64),(128,76)], fill=3)
    d.ellipse((122, 58, 134, 70), fill=0)
    # Angled Prism Pylons left & right + bouncing beam!
    d.line((28, 36, 52, 92), fill=3, width=3)
    d.line((228, 36, 204, 92), fill=3, width=3)
    d.line((40, 64, 128, 64), fill=2, width=2)
    d.line((128, 64, 216, 64), fill=2, width=2)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x07,0x27,0x37], [0x0F,0x01,0x21,0x30],
        [0x0F,0x0C,0x2C,0x30], [0x0F,0x00,0x10,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(2, 6):
        for bx in range(6, 10): attr[by][bx] = 1
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(6,2,24,13)])


def make_panel_vs_solaris():
    """BOSS 6 MANGA CUT-IN: VS. SOLARIS SERAPH — Six-winged mechanical angel & bullet mandala!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    # Starry stratosphere + Halo Ring
    d.ellipse((74, 12, 182, 118), fill=0, outline=2)
    d.ellipse((86, 24, 170, 106), fill=0, outline=1)
    # Six mechanical feather-wings fanning outward
    for wy in (26, 56, 86):
        d.polygon([(114,56),(16,wy),(32,wy+18),(114,72)], fill=1, outline=3)
        d.polygon([(142,56),(240,wy),(224,wy+18),(142,72)], fill=1, outline=3)
    # Celestial Seraph Core
    d.polygon([(128,22),(112,64),(128,106),(144,64)], fill=2, outline=3)
    d.ellipse((120, 56, 136, 72), fill=3)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x01,0x2C,0x30], [0x0F,0x04,0x24,0x30],
        [0x0F,0x07,0x27,0x37], [0x0F,0x00,0x10,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(2, 6):
        for bx in range(6, 10): attr[by][bx] = 2
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(6,2,24,13)])


def make_panel_vs_leviathan():
    """BOSS 7 MANGA CUT-IN: VS. LEVIATHAN-07 — Colossal submarine sea-serpent jaws opening!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    draw_tile_aligned_halftone(img, 8, 8, 248, 120, "hlines", 1)
    # Massive breaching upper & lower armored jaws!
    d.polygon([(16,32),(188,16),(244,54),(160,60),(28,52)], fill=2, outline=3)
    d.polygon([(24,104),(172,116),(244,82),(160,76),(36,88)], fill=1, outline=3)
    # Jagged metallic teeth
    for tx in range(44, 156, 20):
        d.polygon([(tx,52),(tx+8,66),(tx+16,52)], fill=3)
        d.polygon([(tx,86),(tx+8,72),(tx+16,86)], fill=3)
    # Glowing submarine porthole eyes
    d.ellipse((178, 30, 206, 48), fill=3, outline=0)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x01,0x1C,0x30], [0x0F,0x06,0x16,0x27],
        [0x0F,0x0C,0x2C,0x30], [0x0F,0x00,0x10,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(1, 4):
        for bx in range(10, 14): attr[by][bx] = 1
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(2,2,28,13)])


def make_panel_vs_kraal():
    """BOSS 8 MANGA CUT-IN: VS. ARCHON KRAAL — Four-armed Dreadnought Tyrant on armored rails!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    draw_tile_aligned_halftone(img, 8, 8, 248, 120, "hlines", 1)
    # Colossal horned Dreadnought shoulders & cockpit head
    d.polygon([(44,120),(56,40),(96,26),(160,26),(200,40),(212,120)], fill=1, outline=3)
    d.polygon([(96,30),(160,30),(148,74),(108,74)], fill=0, outline=3)
    # Glowing crimson alien warlord visor
    d.polygon([(104,46),(128,54),(152,46),(148,58),(128,64),(108,58)], fill=3)
    # Twin shoulder gatling cannons
    d.rectangle((20, 44, 56, 76), fill=2, outline=3)
    d.rectangle((200, 44, 236, 76), fill=2, outline=3)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x06,0x16,0x30], [0x0F,0x07,0x27,0x30],
        [0x0F,0x05,0x15,0x30], [0x0F,0x00,0x10,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(2, 5):
        for bx in range(6, 10): attr[by][bx] = 2
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(5,2,26,13)])


def make_panel_vs_zorath():
    """FINAL BOSS 9 MANGA CUT-IN: VS. ZORATH-IX, THE UNMAKER — Cosmic World-Eater Sovereign!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    draw_tile_aligned_halftone(img, 8, 8, 248, 120, "sparse", 1)
    # Jagged Cosmic Crown & Towering Eclipse Silhouette
    d.ellipse((64, 14, 192, 122), fill=0, outline=3)
    d.polygon([(128,8),(96,52),(128,40),(160,52)], fill=2, outline=3)
    d.polygon([(68,26),(96,60),(56,74)], fill=1, outline=3)
    d.polygon([(188,26),(160,60),(200,74)], fill=1, outline=3)
    # Three burning cosmic eyes of the Unmaker!
    d.polygon([(86,66),(112,58),(118,74),(92,76)], fill=3)
    d.polygon([(170,66),(144,58),(138,74),(164,76)], fill=3)
    d.ellipse((118, 34, 138, 52), fill=3, outline=0)
    # Void rift core below
    d.polygon([(108,88),(148,88),(128,116)], fill=2, outline=3)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x04,0x15,0x30], [0x0F,0x05,0x16,0x27],
        [0x0F,0x03,0x24,0x30], [0x0F,0x00,0x10,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(2, 6):
        for bx in range(5, 11): attr[by][bx] = 1
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(6,1,25,13)])


def make_panel_ending():
    """GRAND ENDING MANGA SPREAD: Restored Green Vespera at Sunrise with Aegis & Kael!"""
    W, H = 256, 128
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    # Bright Dawn Sky
    draw_tile_aligned_halftone(img, 8, 8, 248, 56, "sparse", 1)
    draw_tile_aligned_halftone(img, 8, 56, 248, 84, "checker", 2)
    # Radiant Sunrise over Ocean & Green Hills
    d.ellipse((96, 36, 160, 100), fill=3, outline=2)
    d.polygon([(8,120),(8,88),(72,80),(128,96),(192,78),(248,90),(248,120)], fill=1, outline=2)
    # Heroic Aegis Strider + Kael standing beside it on the left cliff overlooking reborn Vespera!
    d.rectangle((34, 56, 68, 92), fill=2, outline=3)   # Aegis torso
    d.rectangle((42, 64, 60, 72), fill=3)              # glowing visor
    d.rectangle((24, 58, 34, 82), fill=1, outline=3)
    d.rectangle((68, 58, 78, 82), fill=1, outline=3)
    d.rectangle((38, 92, 48, 114), fill=1, outline=3)
    d.rectangle((54, 92, 64, 114), fill=1, outline=3)
    # Kael standing beside Aegis waving scarf!
    d.ellipse((86, 86, 98, 98), fill=2, outline=3)
    d.rectangle((86, 98, 98, 114), fill=1, outline=3)
    d.polygon([(98,98),(118,92),(116,100),(98,104)], fill=3)
    draw_panel_frame(d, W, H)
    pals = [
        [0x0F,0x0C,0x2C,0x37], [0x0F,0x0A,0x2A,0x30],
        [0x0F,0x01,0x21,0x30], [0x0F,0x00,0x10,0x30],
    ]
    attr = [[0]*16 for _ in range(8)]
    for by in range(5, 8):
        for bx in range(16): attr[by][bx] = 1
    for by in range(3, 8):
        for bx in range(1, 7): attr[by][bx] = 2
    return quantize_panel(img, attr, pals, max_tiles=116, important_box=[(2,4,14,14),(11,4,21,12)])
