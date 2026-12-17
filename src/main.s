; =====================================================================
; COLOSSUS ZERO 3D — Complete 9-Boss + 9-Biome 3D Master Entry Point
; MMC5 Mapper 5: 1024 KiB PRG-ROM + 1024 KiB CHR-ROM + 8 KiB WRAM
; =====================================================================

.macpack longbranch

.include "src/constants.inc"
.include "src/core.s"
.include "src/cinema.s"
.include "src/audio.s"
.include "src/overworld3d.s"      ; BANK06: 9-Biome Zero-Flicker 3D Overworld Engine
.include "src/cinecam.s"          ; BANK06 + fixed: 720-degree intro & spin transitions
.include "src/enemies.s"          ; Fixed: persistent overworld enemies & AI
.include "src/sprites3d.s"        ; BANK17: 3D Projection, Depth Occlusion & Sprite Renderer

; All 9 Unique Multi-Phase Colossus Bosses (1 dedicated 8KB bank each!)
.include "src/platformer.s"       ; BANK08: Boss 1 — FERRO-MAW (Platforming Dismantling)
.include "src/boss2_pipes.s"      ; BANK09: Boss 2 — HYDRO-LITH (Pipes Puzzle Under Fire)
.include "src/boss3_pop.s"        ; BANK10: Boss 3 — MONOLITH-K (Puzzle Pop Crucible)
.include "src/boss4_galspanic.s"  ; BANK11: Boss 4 — CHITIN-VEIL (Gals Panic / Qix)
.include "src/boss5_prism.s"      ; BANK12: Boss 5 — VEX-OSIRIS (Precision Ricochet)
.include "src/boss6_bullethell.s" ; BANK13: Boss 6 — SOLARIS SERAPH (Bullet Hell + Graze)
.include "src/boss7_leviathan.s"  ; BANK14: Boss 7 — LEVIATHAN-07 (Multi-Deck / Belly / Heart)
.include "src/boss8_bastion.s"    ; BANK15: Boss 8 — ARCHON KRAAL (Iron Bastion, 4 Phases + Aegis Rescue!)
.include "src/boss9_starduel.s"   ; BANK16: Boss 9 — ZORATH-IX (Best-of-3 Star Duel Finale!)

; Asset Banks mapped at $A000 via MMC5 PRG_A000 ($5115)
.segment "BANK01"
.include "gen/manga_pack1.inc"
.include "gen/victory.inc"

.segment "BANK02"
.include "gen/manga_pack2.inc"

.segment "BANK03"
.include "gen/manga_pack3.inc"

.segment "BANK04"
.include "gen/manga_pack4.inc"

.segment "BANK07"
.include "gen/ow3d_tables.inc"
.include "gen/views_dir.inc"

.segment "BANK18"
.include "gen/platform_chr.inc"

.segment "BANK19"
.incbin "gen/rooms_phys.bin"

.segment "BANK21"
.include "gen/starduel_nt.inc"

.segment "BANK23"
.include "gen/manga_pack5.inc"

.segment "BANK24"
.include "gen/manga_pack6.inc"

; 288 LZSS+RLE Compressed 3D Biome Views (Banks 25..125, 808 KiB)
.segment "VIEWS3D"
.incbin "gen/views_lz.bin"

; 1024 KiB MMC5 CHR-ROM (Q0..Q2: 3D ExGrafix BG | Q3: All Manga, Bosses & 3D Sprites)
.segment "CHRROM"
.incbin "gen/chr_rom.bin"
