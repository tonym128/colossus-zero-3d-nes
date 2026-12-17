#!/usr/bin/env python3
"""
COLOSSUS ZERO 3D — Master Full-Game MMC5 Asset Compiler

Combines:
  - All 3 x 256 KiB 3D Overworld ExGrafix BG Quarters (bg_chr_q0..q2.bin)
  - All 15 Manga Panels, Shared Font, Boss 1 Quarry & Bosses 2-9 CHR (tools/make_assets.py & friends)
  - 3D Scaled & Rotated Sprites (Aegis Mech, Pilot Kael, Rust-Hounds, FX) + 3D HUD Font
  -> Single 1024 KiB MMC5 CHR-ROM (gen/chr_rom.bin)!

Also emits PRG assembly asset packs:
  - gen/manga_pack1.inc .. gen/manga_pack6.inc  (NT + Attr + Pal; CHR lives in CHR-ROM!)
  - gen/platform_chr.inc                        (512px Quarry Arena NT/Attr/Col)
  - gen/sound_data.inc                          (All 10 multi-genre 2A03 tracks!)
  - gen/ow3d_tables.inc                         (3D projection, 9-room metadata, palettes, spawns!)
"""
import math
import os
import sys

# 2D art, music & world data: make_assets.py, manga_art.py, music_gen.py, world_data.py and
# starduel_art.py are copies of the original Colossus Zero generators (imported as `tools.x`).
TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TOOLS_DIR), TOOLS_DIR]
import make_assets as cz_assets
from tools.manga_art import (
    rle_encode,
    make_panel_intro1, make_panel_intro2, make_panel_intro3,
    make_panel_title, make_panel_vs_ferromaw,
    make_panel_vs_hydrolith, make_panel_vs_monolithk, make_panel_vs_chitinveil,
    make_panel_vs_vexosiris, make_panel_vs_solaris, make_panel_vs_leviathan,
    make_panel_vs_kraal, make_panel_vs_zorath, make_panel_ending,
)
from tools.music_gen import nes_period_table, build_songs
from tools.world_data import ROOMS
from tools import bastion_art, chitin_art, leviathan_art, solaris_art, starduel_art, victory_art

# Reuse our 3D sprite renderer!
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_assets import (
    pat_to_tile, encode_nes_tile, FONT_5X7,
    mech_parts, pilot_parts, hound_parts, stalker_parts, drone_parts,
    build_entity_banks, build_shared_fx_1kb, ENEMY_SPECIES,
)

os.makedirs("gen", exist_ok=True)


Q3_BANK_BASE = 44  # first 4 KB ExGrafix bank of Room 8's tiles (keep in sync with render_9rooms.c)


def fmt_bytes(data: bytes, label: str = None) -> str:
    lines = []
    if label:
        lines.append(f"{label}:")
    for i in range(0, len(data), 16):
        chunk = data[i:i + 16]
        lines.append("    .byte " + ",".join(f"${b:02X}" for b in chunk))
    return "\n".join(lines) + "\n"


def make_4kb_bg_bank(font_raw: bytes, tiles_at_0600: bytes) -> bytes:
    """Build exact 4 KiB ($0000-$0FFF) BG CHR bank: font at $0000-$05FF, custom tiles at $0600+."""
    buf = bytearray(4096)
    buf[0 : len(font_raw)] = font_raw
    end = min(4096, 0x0600 + len(tiles_at_0600))
    buf[0x0600 : end] = tiles_at_0600[: end - 0x0600]
    return bytes(buf)


def make_4kb_spr_bank(spr_raw: bytes) -> bytes:
    """Pad a 2D sprite sheet to 4 KiB ($1000-$1FFF)."""
    buf = bytearray(4096)
    buf[: min(4096, len(spr_raw))] = spr_raw[:4096]
    return bytes(buf)


def build_ow3d_hud_font_2kb() -> bytes:
    """2 KiB 3D Overworld Top HUD Font (banks $54..$55 in Quarter 3).
    Includes HP pips ($01/$02), divider ($03), heart + oxygen bubble ($04..$07),
    Colossus Zero Seal icons ($0C=unbroken, $0D=lit gold seal), and crisp 1px-shifted ASCII!
    """
    tiles = [bytes(16) for _ in range(128)]
    tiles[0x01] = pat_to_tile([
        "........",".333333.",".322223.",".322223.",".322223.",".311113.",".111111.","........"
    ])
    tiles[0x02] = pat_to_tile([
        "........",".111111.",".1....1.",".1....1.",".1....1.",".1....1.",".111111.","........"
    ])
    tiles[0x03] = pat_to_tile([
        "........","........","33333333","22222222","11111111","........","........","........"
    ])
    # $04/$05 heart, $06/$07 oxygen bubble (full, empty)
    tiles[0x04] = pat_to_tile([
        "........",".33.33..","3223223.","3222223.",".32223..","..323...","...3....","........"
    ])
    tiles[0x05] = pat_to_tile([
        "........",".11.11..","1..1..1.","1.....1.",".1...1..","..1.1...","...1....","........"
    ])
    tiles[0x06] = pat_to_tile([
        "........","..333...",".32223..","3233223.","3232223.",".32223..","..333...","........"
    ])
    tiles[0x07] = pat_to_tile([
        "........","..111...",".1...1..","1.....1.","1.....1.",".1...1..","..111...","........"
    ])
    # $0C: Unbroken Seal Ring, $0D: Lit Gold Broken Seal (from Colossus Zero!)
    tiles[0x0C] = pat_to_tile([
        "...11...","..1..1..",".1....1.","1......1","1......1",".1....1.","..1..1..","...11..."
    ])
    tiles[0x0D] = pat_to_tile([
        "...33...","..3223..",".323323.","32333323","32333323",".322223.","..3223..","...33..."
    ])

    for code in range(0x20, 0x60):
        g = FONT_5X7.get(chr(code))
        if not g:
            continue
        px = [[0]*8 for _ in range(8)]
        for ry in range(7):
            for rx in range(5):
                if g[ry][rx] == '1':
                    if ry + 1 < 8 and rx + 2 < 8:
                        px[ry + 1][rx + 2] = 1
        for ry in range(7):
            for rx in range(5):
                if g[ry][rx] == '1':
                    ty = min(7, ry + 1)
                    px[ty][rx + 1] = 3
        tiles[code] = encode_nes_tile(px)
    return b"".join(tiles)


def emit_panel_nt_only(name: str, panel: dict) -> str:
    """Emit ONLY Palette + Attr + RLE NT (CHR is bank-switched directly from MMC5 CHR-ROM!)."""
    nt_rle = rle_encode(panel["nt"])
    pal_bytes = bytes(c for p in panel["palettes"] for c in p)
    s = f"; === MANGA PANEL (CHR in MMC5 CHR-ROM): {name} ({panel['tile_count']} tiles) ===\n"
    s += fmt_bytes(pal_bytes, f"{name}_pal")
    s += fmt_bytes(panel["attr"], f"{name}_attr")
    s += fmt_bytes(nt_rle, f"{name}_nt_rle")
    return s


def write_ow3d_tables_inc():
    """Write 3D projection tables (matching tools/render_9rooms.c: pitch=35deg, scale=1.22, U0=192, V0=166)
    plus all 9 Colossus Zero room names, palettes, boss IDs, healed palette, and enemy spawns!
    """
    deg = 35.0
    sc = 1.22
    se = math.sin(math.radians(deg))
    ce = math.cos(math.radians(deg))

    def s8(v):
        return max(-127, min(127, int(round(v)))) & 0xFF

    def fmt_tbl(name, vals):
        lines = [f"{name}:"]
        for i in range(0, len(vals), 16):
            lines.append("    .byte " + ",".join(f"${v:02X}" for v in vals[i:i+16]))
        return "\n".join(lines) + "\n"

    # 24 camera yaw angles (15-deg exact increments -> cardinal & 45-deg exact!)
    pu_x, pu_y, pv_x, pv_y, pd_x, pd_y = [], [], [], [], [], []
    for y in range(24):
        th = y * (2.0 * math.pi / 24.0)
        ct, st = math.cos(th), math.sin(th)
        pu_x.append(s8(sc * ct * 64.0))
        pu_y.append(s8(sc * st * 64.0))
        pv_x.append(s8(-sc * st * se * 64.0))
        pv_y.append(s8( sc * ct * se * 64.0))
        pd_x.append(s8(-st * ce * 44.8))
        pd_y.append(s8( ct * ce * 44.8))

    # 32-direction entity movement sin/cos tables (unchanged smooth 32-way motion!)
    cos32, sin32 = [], []
    for d in range(32):
        th = d * (2.0 * math.pi / 32.0)
        cos32.append(s8(math.cos(th) * 120.0))
        sin32.append(s8(math.sin(th) * 120.0))

    # Exact mapping between 24-step camera yaw (0..23) and 32-step entity dir (0..31)
    yaw24_to_dir32 = [int(round(y * 32.0 / 24.0)) & 31 for y in range(24)]
    dir32_to_snap_yaw24 = [int(round(((16 - d) & 31) * 24.0 / 32.0)) % 24 for d in range(32)]
    yaw_compass = [int(round(y * 8.0 / 24.0)) & 7 for y in range(24)]
    room24_off = [r * 24 for r in range(9)]

    pv_z = s8(sc * ce * 64.0)
    pd_z = s8(se * 44.8)

    # Row offset tables for 48-wide view (NT & ExRAM), 24-wide depth, and 32-wide NT0
    row48_lo = [(y * 48) & 0xFF for y in range(38)]
    row48_hi = [((y * 48) >> 8) & 0xFF for y in range(38)]
    row24_lo = [(y * 24) & 0xFF for y in range(38)]
    row24_hi = [((y * 24) >> 8) & 0xFF for y in range(38)]
    row32_lo = [(y * 32) & 0xFF for y in range(30)]
    row32_hi = [((y * 32) >> 8) & 0xFF for y in range(30)]

    dir32_pose, dir32_flip = [], []
    for a in range(32):
        octant = ((a + 2) & 31) >> 2
        if octant <= 4:
            dir32_pose.append(octant)
            dir32_flip.append(0)
        else:
            dir32_pose.append(8 - octant)
            dir32_flip.append(1)

    deg_bytes = []
    for y in range(24):
        d = (y * 15) % 360
        deg_bytes.extend(ord(c) for c in f"{d:03d}")

    # Biome-themed 3D Enemy Species & SPR2 Palettes!
    room_en_pal = [
        0x0F, 0x06, 0x16, 0x37,  # 0 Caldera: Volcanic Crimson + White-Hot Eyes
        0x0F, 0x03, 0x1A, 0x2B,  # 1 Sporewood: Violet + Emerald + Luminous Mint Spores
        0x0F, 0x07, 0x1C, 0x28,  # 2 Glass Dunes: Umber + Teal Shell + Golden Eyes
        0x0F, 0x01, 0x1C, 0x30,  # 3 Aqueduct: Deep Navy + Cyan Armor + Bright Optic
        0x0F, 0x06, 0x16, 0x27,  # 4 Ashen Hub: Rust + Crimson + Gold
        0x0F, 0x02, 0x21, 0x30,  # 5 Cryo Ridge: Indigo + Frost Blue + Ice Optic
        0x0F, 0x06, 0x16, 0x27,  # 6 Rust Canyon: Rust + Crimson + Gold
        0x0F, 0x00, 0x16, 0x27,  # 7 Iron Bastion: Gunmetal + Crimson + Brass
        0x0F, 0x01, 0x12, 0x3C,  # 8 Trench Shore: Abyssal Blue + Cerulean + Aqua Glow
    ]

    with open("gen/ow3d_tables.inc", "w") as f:
        f.write("; AUTO-GENERATED BY tools/build_full_assets.py (24-Angle + 3 Biome Enemies!)\n")
        f.write(f"PROJ_VZ_CONST = ${pv_z:02X}\n")
        f.write(f"PROJ_DZ_CONST = ${pd_z:02X}\n")
        f.write(fmt_tbl("proj_ux", pu_x))
        f.write(fmt_tbl("proj_uy", pu_y))
        f.write(fmt_tbl("proj_vx", pv_x))
        f.write(fmt_tbl("proj_vy", pv_y))
        f.write(fmt_tbl("proj_dx", pd_x))
        f.write(fmt_tbl("proj_dy", pd_y))
        f.write(fmt_tbl("cos32_tbl", cos32))
        f.write(fmt_tbl("sin32_tbl", sin32))
        f.write(fmt_tbl("yaw24_to_dir32", yaw24_to_dir32))
        f.write(fmt_tbl("dir32_to_snap_yaw24", dir32_to_snap_yaw24))
        f.write(fmt_tbl("room24_off", room24_off))
        f.write(fmt_tbl("row48_lo", row48_lo))
        f.write(fmt_tbl("row48_hi", row48_hi))
        f.write(fmt_tbl("row24_lo", row24_lo))
        f.write(fmt_tbl("row24_hi", row24_hi))
        f.write(fmt_tbl("row32_lo", row32_lo))
        f.write(fmt_tbl("row32_hi", row32_hi))
        f.write(fmt_tbl("dir32_pose", dir32_pose))
        f.write(fmt_tbl("dir32_flip", dir32_flip))
        f.write(fmt_tbl("mod30_tbl", [i % 30 for i in range(64)]))
        f.write(fmt_tbl("yaw_compass_tbl", yaw_compass))
        f.write(fmt_tbl("yaw_deg_str", deg_bytes))
        f.write(fmt_tbl("room_en_pal", room_en_pal))

        # 9-Room Metadata matching tools/world_data.py!
        f.write("\n; === 9 INTERCONNECTED 3D BIOME ROOMS ===\n")
        f.write("room_pal_lo:\n    .byte " + ",".join(f"<room{i}_pal" for i in range(9)) + "\n")
        f.write("room_pal_hi:\n    .byte " + ",".join(f">room{i}_pal" for i in range(9)) + "\n")
        f.write("room_name_lo:\n    .byte " + ",".join(f"<room{i}_name" for i in range(9)) + "\n")
        f.write("room_name_hi:\n    .byte " + ",".join(f">room{i}_name" for i in range(9)) + "\n")
        f.write("room_boss_id:\n    .byte " + ",".join(str(r["boss_id"]) for r in ROOMS) + "\n")
        f.write("room_en_x:\n")
        for r in ROOMS:
            f.write("    .byte " + ",".join(str(p[0]) for p in r["en_xy"]) + "\n")
        f.write("room_en_y:\n")
        for r in ROOMS:
            f.write("    .byte " + ",".join(str(p[1]) for p in r["en_xy"]) + "\n")
        for i, r in enumerate(ROOMS):
            f.write(f'room{i}_name: .byte "{r["name"]}", 0\n')
        # Synced room0_pal..room8_pal are emitted directly by render_9rooms into views_dir.inc!
        f.write(fmt_bytes(bytes(ROOMS[6]["pal_healed"]), "room6_pal_healed"))


def save_enemy_preview(previews):
    """gen/previews/enemies_sheet.png: one row per species, sizes 1 and 3, 5 yaws each."""
    from PIL import Image
    pal = [(16, 12, 28), (124, 24, 16), (212, 48, 28), (248, 184, 56)]
    img = Image.new("RGB", (10 * 18, 9 * 34), pal[0])
    for row, prev in enumerate(previews):
        for col, spr in enumerate(list(prev[0]) + list(prev[2])):
            for y in range(32):
                for x in range(16):
                    img.putpixel((col * 18 + x, row * 34 + y), pal[int(spr[y, x])])
    img.resize((img.width * 4, img.height * 4), Image.NEAREST).save("gen/previews/enemies_sheet.png")


def main():
    print("=== COLOSSUS ZERO 3D — Full-Game MMC5 Asset Compiler ===")

    # 1. Build all 15 Manga Panels & 2D CHR banks from original Colossus Zero
    font_raw = cz_assets.build_font_chr()
    ow_spr_raw = cz_assets.build_ow_sprite_tiles()
    plat_bg_raw = cz_assets.build_platform_bg_tiles()
    plat_spr_raw = cz_assets.build_platform_sprite_tiles()
    boss_bg_raw = cz_assets.build_bosses_bg_tiles()
    boss_spr_raw = cz_assets.build_bosses_spr_tiles()

    panels_spec = [
        ("panel_intro1",       make_panel_intro1()),
        ("panel_intro2",       make_panel_intro2()),
        ("panel_intro3",       make_panel_intro3()),
        ("panel_title",        make_panel_title()),
        ("panel_vs_ferromaw",  make_panel_vs_ferromaw()),
        ("(free)",             {"chr": b""}),
        ("panel_vs_hydrolith", make_panel_vs_hydrolith()),
        ("panel_vs_monolithk", make_panel_vs_monolithk()),
        ("panel_vs_chitinveil",make_panel_vs_chitinveil()),
        ("panel_vs_vexosiris", make_panel_vs_vexosiris()),
        ("panel_vs_solaris",   make_panel_vs_solaris()),
        ("panel_vs_leviathan", make_panel_vs_leviathan()),
        ("panel_vs_kraal",     make_panel_vs_kraal()),
        ("panel_vs_zorath",    make_panel_vs_zorath()),
        ("panel_ending",       make_panel_ending()),
    ]
    print(f"  Built all {len(panels_spec)} manga panels + 9-boss CHR tilesets")

    # Write Manga PRG packs (NT + Attr + Pal only; CHR lives in Quarter 3 of CHR-ROM!)
    pack_groups = [
        ("gen/manga_pack1.inc", [0, 1]),
        ("gen/manga_pack2.inc", [2, 3]),
        ("gen/manga_pack3.inc", [4]),                  # slot 5 is free: victories have their own scheme
        ("gen/manga_pack4.inc", [6, 7, 8]),
        ("gen/manga_pack5.inc", [9, 10, 11]),
        ("gen/manga_pack6.inc", [12, 13, 14]),
    ]
    for path, idxs in pack_groups:
        with open(path, "w") as f:
            for idx in idxs:
                name, p = panels_spec[idx]
                f.write(emit_panel_nt_only(name, p))

    # Write Boss 1 Quarry 512px Arena NT/Attr/Col (gen/platform_chr.inc)
    q_ntl, q_ntr, q_al, q_ar, q_col = cz_assets.compile_quarry_arena()
    with open("gen/platform_chr.inc", "w") as f:
        f.write(fmt_bytes(q_ntl, "quarry_nt_l_rle"))
        f.write(fmt_bytes(q_ntr, "quarry_nt_r_rle"))
        f.write(fmt_bytes(q_al,  "quarry_attr_l"))
        f.write(fmt_bytes(q_ar,  "quarry_attr_r"))
        f.write(fmt_bytes(q_col, "quarry_col"))

    # Write All 10 Multi-Genre 2A03 Soundtrack Songs (gen/sound_data.inc)
    periods = nes_period_table()
    songs = build_songs()
    with open("gen/sound_data.inc", "w") as f:
        f.write(fmt_bytes(bytes(p & 0xFF for p in periods), "nes_period_lo"))
        f.write(fmt_bytes(bytes((p >> 8) & 0x07 for p in periods), "nes_period_hi"))
        f.write(f"SONG_COUNT = {len(songs)}\n")
        f.write("song_speed_tbl:\n    .byte " + ",".join(str(s[2]) for s in songs) + "\n")
        for ch_name in ("p1", "p2", "tri", "noi"):
            f.write(f"song_{ch_name}_lo:\n    .byte " + ",".join(f"<song{i}_{ch_name}" for i in range(len(songs))) + "\n")
            f.write(f"song_{ch_name}_hi:\n    .byte " + ",".join(f">song{i}_{ch_name}" for i in range(len(songs))) + "\n")
        for i, (title, genre, spd, p1s, p2s, tris, nois) in enumerate(songs):
            f.write(f"; Track {i}: {title} ({genre})\n")
            f.write(fmt_bytes(p1s, f"song{i}_p1"))
            f.write(fmt_bytes(p2s, f"song{i}_p2"))
            f.write(fmt_bytes(tris, f"song{i}_tri"))
            f.write(fmt_bytes(nois, f"song{i}_noi"))
    print(f"  Compiled {len(songs)} multi-genre 2A03 tracks -> gen/sound_data.inc")

    # 2. Build 2x2 SSAA Outlined 3D Overworld Sprites (Mech, Pilot & 3 Biome Enemy Species!)
    print("  Rendering 2x2 SSAA 3D Sprites (Mech, Pilot & 9 biome species)...")
    # 4 depth sizes x 2 walk frames = 8 KB each (calc_sprite_scale only yields sizes 1..4)
    mech_banks, _  = build_entity_banks(mech_parts,  3, 2, [1.08, 1.24, 1.40, 1.56])
    pilot_banks, _ = build_entity_banks(pilot_parts, 2, 2, [0.92, 1.08, 1.22, 1.38])
    enemy_banks = [build_entity_banks(fn, 2, 2, sc) for fn, sc in ENEMY_SPECIES]
    save_enemy_preview([prev for _, prev in enemy_banks])
    fx_bank = build_shared_fx_1kb()                                            #  1 KB
    ow3d_hud = build_ow3d_hud_font_2kb()                                       #  2 KB

    # 3. Assemble Quarter 3 ($5130=3, 256 KiB = 256 x 1 KiB banks: $00..$FF)
    q3 = bytearray()
    q3.extend(make_4kb_bg_bank(font_raw, b""))         # $00..$03: Font only (4 KB)
    for name, p in panels_spec:                        # $04..$3F: 15 Manga Panels (60 KB)
        q3.extend(make_4kb_bg_bank(font_raw, p["chr"]))
    assert len(q3) == 0x40 * 1024
    q3.extend(make_4kb_bg_bank(font_raw, plat_bg_raw)) # $40..$43: Boss 1 BG (4 KB)
    q3.extend(make_4kb_bg_bank(font_raw, boss_bg_raw)) # $44..$47: Bosses 2-9 BG (4 KB)
    q3.extend(make_4kb_spr_bank(ow_spr_raw))           # $48..$4B: Cinema/2D SPR (4 KB)
    q3.extend(make_4kb_spr_bank(plat_spr_raw))         # $4C..$4F: Boss 1 SPR (4 KB)
    q3.extend(make_4kb_spr_bank(boss_spr_raw))         # $50..$53: Bosses 2-9 SPR (4 KB)
    assert len(q3) == 0x54 * 1024
    q3.extend(ow3d_hud)                                # $54..$55: 3D HUD Font (2 KB)
    q3.extend(fx_bank)                                 # $56:      3D Shared FX (1 KB)
    q3.extend(mech_banks)                              # $57..$5E: 3D Aegis Mech (8 KB)
    q3.extend(pilot_banks)                             # $5F..$66: 3D Pilot Kael (8 KB)
    for banks, _ in enemy_banks:                       # $67..$AE: 9 biome species (8 KB each)
        q3.extend(banks)
    q3.extend(bytes(-len(q3) % 4096))                  # Align to a 4 KB ExGrafix bank
    assert len(q3) == Q3_BANK_BASE * 4096

    # Every 2D background set starts with the same 1 KB of font. The engine always maps
    # the copy at $00, so the other 17 pages are free: the Star Duel and Iron Bastion art lives there.
    spare = [k * 4 for k in range(1, 18)]
    assert all(q3[p * 1024:(p + 1) * 1024] == q3[:1024] for p in spare)
    # So are the empty tails of the boss and cinema tile sets, and the padding page.
    spare += [p for p in (*range(0x41, 0x54), 0xAF) if not any(q3[p * 1024:(p + 1) * 1024])]

    spare += [0x19, 0x1A, 0x1B]                        # the free panel slot
    q3[0x19 * 1024:0x1C * 1024] = bytes(3 * 1024)
    def stash(data):
        pages = []
        for i in range(0, len(data), 1024):
            page = spare.pop(0)
            q3[page * 1024:(page + 1) * 1024] = data[i:i + 1024].ljust(1024, b"\0")
            pages.append(page)
        return pages

    sd_spr, sd_ids = starduel_art.build_sprites()
    assert len(sd_spr) <= 3072
    sd_spr_pages = stash(bytes(sd_spr).ljust(3072, b"\0"))
    sd_spr_pages.append(sd_spr_pages[-1])              # fourth page is never drawn
    sd_bg_pages = []
    with open("gen/starduel_nt.inc", "w") as f:
        for i, kind in enumerate(("ocean", "lava", "hole")):
            chr_, nt, _ = starduel_art.build_arena(i, kind)
            assert len(chr_) <= 3072 - 0x600
            pages = stash(make_4kb_bg_bank(font_raw, bytes(chr_))[1024:3072])
            sd_bg_pages += pages + pages[-1:]          # tiles $C0+ are never used
            f.write(fmt_bytes(rle_encode(nt), f"sd_nt{i}_rle"))
    with open("gen/starduel_tables.inc", "w") as f:
        f.write(starduel_art.build_tables(sd_ids))
        f.write(fmt_bytes(bytes(sd_bg_pages), "sd_chr_bg"))
        f.write(fmt_bytes(bytes(sd_spr_pages), "sd_chr_spr"))
    print(f"  Star Duel: {len(sd_spr) // 16} sprite tiles + 3 arenas")

    kb_spr, kb_ids, kb_half, kb_aegis = bastion_art.build_sprites()
    kb_bg, kb_nt, _, kb_n = bastion_art.build_hall()
    kb_bg_pages = stash(kb_bg.ljust(2048, b"\0"))
    assert len(kb_spr) <= 1024
    kb_spr_pages = stash(kb_spr.ljust(1024, b"\0")) * 2
    assert len(kb_bg_pages) == 2
    with open("gen/bastion_tables.inc", "w") as f:
        f.write(bastion_art.build_tables(kb_ids, kb_half, kb_aegis, kb_nt))
        f.write(fmt_bytes(bytes(kb_bg_pages), "kb_chr_bg"))
        f.write(fmt_bytes(bytes(kb_spr_pages), "kb_chr_spr"))
    print(f"  Iron Bastion: {len(kb_spr) // 16} sprite + {kb_n} BG tiles")

    lv_spr, lv_ids, lv_head = leviathan_art.build_sprites()
    lv_stages, lv_heart_open, lv_extra, _ = leviathan_art.build_stages()
    assert len(lv_spr) <= 1024
    lv_spr_page = stash(lv_spr.ljust(1024, b"\0"))
    lv_bg_pages = [stash(c.ljust(2048, b"\0")) for c, _ in lv_stages]
    lv_open_page = stash(lv_heart_open)
    with open("gen/leviathan_tables.inc", "w") as f:
        f.write(leviathan_art.build_tables(lv_ids, lv_head, lv_stages, lv_extra))
        f.write(f"LV_CHR_SPR = ${lv_spr_page[0]:02X}\nLV_CHR_HEART = ${lv_bg_pages[2][1]:02X}\nLV_CHR_OPEN = ${lv_open_page[0]:02X}\n")
        f.write(fmt_bytes(bytes(p for pp in lv_bg_pages for p in pp), "lv_chr_bg"))
    print(f"  Leviathan: {len(lv_spr) // 16} sprite tiles + 3 stages")

    cv_bg, cv_ids, cv_art, cv_attr, _ = chitin_art.build_field()
    cv_spr, cv_sids = chitin_art.build_sprites()
    cv_bg_pages = stash(make_4kb_bg_bank(font_raw, cv_bg)[1024:])       # font tail + tiles $60..$FF
    cv_spr_page = stash(cv_spr.ljust(1024, b"\0"))
    with open("gen/chitin_tables.inc", "w") as f:
        f.write(chitin_art.build_tables(cv_ids, cv_sids, cv_art, cv_attr))
        f.write(f"CV_CHR_SPR = ${cv_spr_page[0]:02X}\n")
        f.write(fmt_bytes(bytes(cv_bg_pages), "cv_chr_bg"))
    print(f"  Chitin-Veil: {len(cv_spr) // 16} sprite + {len(cv_bg) // 16} BG tiles")

    ss_bg, ss_nt, ss_attr, _ = solaris_art.build_bg()
    ss_spr, ss_ids = solaris_art.build_sprites()
    ss_bg_pages = stash(make_4kb_bg_bank(font_raw, ss_bg)[1024:])
    ss_spr_page = stash(ss_spr.ljust(1024, b"\0"))
    with open("gen/solaris_tables.inc", "w") as f:
        f.write(solaris_art.build_tables(ss_ids, ss_nt, ss_attr))
        f.write(f"SS_CHR_SPR = ${ss_spr_page[0]:02X}\n")
        f.write(fmt_bytes(bytes(ss_bg_pages), "ss_chr_bg"))
    print(f"  Solaris Seraph: {len(ss_spr) // 16} sprite + {len(ss_bg) // 16} BG tiles, {len(spare)} spare 1 KB pages left")

    # Victory panels: one page with the font tail and 32 shared tiles, then 88 tiles of their own in
    # the space that is left: whole pages, the unused ends of cut-in panels, the unused last 24 tiles
    # of enemy pages (tiles 0-39 there are all drawn, blank or not).
    # $02/$03 belong to the font-only set, whose screens never show a tile above $5F.
    vic_common, vics = victory_art.pack()
    vic_page = stash(font_raw[0x400:0x600] + b"".join(vic_common))[0]
    tails = []
    for k, (_, p) in enumerate(panels_spec):
        n = 0x60 + len(p["chr"]) // 16 - 0xC0
        if 0 < n <= 20:
            tails.append((k * 4 + 7, n))
    tails.sort(key=lambda t: t[1])
    assert len(tails) >= 4 and len(spare) >= 4, (tails, spare)
    first = [(p, 0) for p in [2, 3] + spare[:4]] + tails[:2]
    second = [(p, 40) for p in range(0x67, 0x6D)] + tails[2:4]
    del spare[:4]
    with open("gen/victory.inc", "w") as f:
        for i, p in enumerate(vics):
            (p2, s2), (p3, s3) = first[i], second[i]
            room = 64 - s2
            assert room + 64 - s3 >= len(p["chr"])
            f.write(emit_panel_nt_only(f"panel_victory{i + 1}", dict(p, nt=bytes(
                0x60 + t if k == "c" else 0x80 + s2 + t if t < room else 0xC0 + s3 + t - room for k, t in p["nt"]))))
            for page, at, data in ((p2, s2, p["chr"][:room]), (p3, s3, p["chr"][room:])):
                at = page * 1024 + at * 16
                data = b"".join(data)
                assert not any(q3[at:at + len(data)]), f"page ${page:02X} is in use"
                q3[at:at + len(data)] = data
    with open("gen/victory_pages.inc", "w") as f:
        f.write(f"VIC_COMMON = ${vic_page:02X}\n")
        f.write(fmt_bytes(bytes(p for p, _ in first), "vic_page2") + fmt_bytes(bytes(p for p, _ in second), "vic_page3"))
    print(f"  8 victory panels, {len(spare)} spare 1 KB pages left")

    # Rest of Quarter 3: ExGrafix BG tiles for Room 8 (Trench Shore)
    with open("gen/bg_chr_q3.bin", "rb") as f:
        q3_bg = f.read()
    assert len(q3_bg) == (64 - Q3_BANK_BASE) * 4096, f"Unexpected bg_chr_q3.bin size {len(q3_bg)}"
    q3.extend(q3_bg)
    assert len(q3) == 256 * 1024

    # 4. Assemble complete 1024 KiB MMC5 CHR-ROM (Q0 + Q1 + Q2 + Q3 = 56,064 3D BG tiles + ALL 2D/3D Sprites!)
    with open("gen/bg_chr_q0.bin", "rb") as f: q0 = f.read()
    with open("gen/bg_chr_q1.bin", "rb") as f: q1 = f.read()
    with open("gen/bg_chr_q2.bin", "rb") as f: q2 = f.read()
    assert len(q0) == len(q1) == len(q2) == len(q3) == 256 * 1024
    with open("gen/chr_rom.bin", "wb") as f:
        f.write(q0)
        f.write(q1)
        f.write(q2)
        f.write(q3)
    print(f"  Assembled 1024 KiB MMC5 CHR-ROM ({3 * 16384 + (64 - Q3_BANK_BASE) * 256} 3D BG tiles + 2D/3D sprites)")

    # 5. Write 3D Overworld projection & 9-room metadata tables
    write_ow3d_tables_inc()
    print("  SUCCESS! All full-game assets generated.")


if __name__ == "__main__":
    main()
