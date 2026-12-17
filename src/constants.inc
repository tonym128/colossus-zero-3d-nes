; =====================================================================
; COLOSSUS ZERO 3D — Full 9-Boss + 9-Biome 3D Overworld MMC5 Constants
; =====================================================================

; PPU Registers
PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
OAMDATA   = $2004
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014

; APU Registers
SQ1_VOL   = $4000
SQ1_SWEEP = $4001
SQ1_LO    = $4002
SQ1_HI    = $4003
SQ2_VOL   = $4004
SQ2_SWEEP = $4005
SQ2_LO    = $4006
SQ2_HI    = $4007
TRI_LIN   = $4008
TRI_LO    = $400A
TRI_HI    = $400B
NOI_VOL   = $400C
NOI_LO    = $400E
NOI_HI    = $400F
APU_STAT  = $4015
APU_FRAME = $4017
JOY1      = $4016

; MMC5 Hardware Registers
MMC5_PRG_MODE = $5100   ; $03 = 4 x 8KB PRG banks
MMC5_CHR_MODE = $5101   ; $03 = 8 x 1KB CHR banks
MMC5_RAM_PRO1 = $5102   ; $02 = unlock WRAM
MMC5_RAM_PRO2 = $5103   ; $01 = unlock WRAM
MMC5_EX_MODE  = $5104   ; $00=NT, $01=ExGrafix, $02=CPU RAM
MMC5_NT_MAP   = $5105   ; $44=Vertical(2D), $00=All NT0(3D), $55=All NT1(HUD)
MMC5_PRG_RAM  = $5113   ; $6000-$7FFF WRAM bank
MMC5_PRG_8000 = $5114   ; $8000-$9FFF ($80|bank)
MMC5_PRG_A000 = $5115   ; $A000-$BFFF ($80|bank)
MMC5_PRG_C000 = $5116   ; $C000-$DFFF ($80|126 FIXED!)
MMC5_PRG_E000 = $5117   ; $E000-$FFFF (127 FIXED!)
MMC5_CHR_SP0  = $5120
MMC5_CHR_SP1  = $5121
MMC5_CHR_SP2  = $5122
MMC5_CHR_SP3  = $5123
MMC5_CHR_SP4  = $5124
MMC5_CHR_SP5  = $5125
MMC5_CHR_SP6  = $5126
MMC5_CHR_SP7  = $5127
MMC5_CHR_BG0  = $5128
MMC5_CHR_BG1  = $5129
MMC5_CHR_BG2  = $512A
MMC5_CHR_BG3  = $512B
MMC5_CHR_HI   = $5130   ; 0..2 = 3D Biome ExGrafix quarters, 3 = 2D Manga/Boss/Sprites!
MMC5_IRQ_LINE = $5203
MMC5_IRQ_STAT = $5204
MMC5_MUL_A    = $5205
MMC5_MUL_B    = $5206
MMC5_EXRAM    = $5C00

; Button Masks
BTN_A      = $80
BTN_B      = $40
BTN_SELECT = $20
BTN_START  = $10
BTN_UP     = $08
BTN_DOWN   = $04
BTN_LEFT   = $02
BTN_RIGHT  = $01

; PRG Bank IDs (8KB banks) — 100% compatible with Colossus Zero!
BANK_CINEMA     = 0
BANK_MANGA1     = 1
BANK_MANGA2     = 2
BANK_MANGA3     = 3
BANK_MANGA4     = 4
BANK_AUDIO      = 5
BANK_OVERWORLD  = 6
BANK_OW_ASSETS  = 7
BANK_BOSS1      = 8
BANK_BOSS2      = 9
BANK_BOSS3      = 10
BANK_BOSS4      = 11
BANK_BOSS5      = 12
BANK_BOSS6      = 13
BANK_BOSS7      = 14
BANK_BOSS8      = 15
BANK_BOSS9      = 16
BANK_OW3D_SPR   = 17
BANK_PLAT_ART   = 18
BANK_PHYS0      = 19
BANK_PHYS1      = 20
BANK_STARDUEL   = 21  ; $A000 Boss 9 Star Duel arena nametables
BANK_MANGA5     = 23
BANK_MANGA6     = 24
BANK_FIXED_C000 = 126
BANK_FIXED_E000 = 127
BANK_PLATFORM   = BANK_BOSS1

; Quarter 3 ($5130 = 3) 1KB CHR Bank Indices ($00..$7A)
CHR_2D_FONT     = $00   ; $00..$03: Font only (4KB)
CHR_2D_PANELS   = $04   ; $04..$3F: 15 Manga Panels (panel_id*4 + 4)
CHR_2D_BOSS1_BG = $40   ; $40..$43: Boss 1 Quarry BG
CHR_2D_BOSS_BG  = $44   ; $44..$47: Bosses 2-9 Shared BG
CHR_2D_CINE_SPR = $48   ; $48..$4B: Cinema Sprites
CHR_2D_BOSS1_SP = $4C   ; $4C..$4F: Boss 1 Sprites
CHR_2D_BOSS_SP  = $50   ; $50..$53: Bosses 2-9 Shared Sprites
CHR_3D_HUD_LO   = $54   ; $54..$55: 3D Overworld Top HUD Font (2KB)
CHR_3D_HUD_HI   = $55
CHR_3D_FX       = $56   ; $56:      3D Shared FX Sprites ($5127)
; Actor banks: 4 depth sizes x 2 walk frames. Bases are 2 low because the
; renderer adds size*2 with size = 1..4.
CHR_MECH_BASE    = $57-2 ; $57..$5E: 3D Aegis Mech
CHR_PILOT_BASE   = $5F-2 ; $5F..$66: 3D Pilot Kael
CHR_FOE_BASE     = $67   ; $67..$AE: 9 biome species x 8 KB, indexed by home room

; 3D Shared FX 8x16 OAM Tile IDs (odd -> pattern table $1000, $5127 = $1C00)
TILE_SHAD_S     = $C1
TILE_SHAD_M     = $C3
TILE_SHAD_L     = $C5
TILE_PLASMA     = $C7
TILE_EXPL0      = $C9
TILE_EXPL1      = $CB
TILE_COMPASS    = $CD
TILE_RETICLE    = $CF
TILE_THRUST     = $D1
TILE_FLAME0     = $D3
TILE_FLAME1     = $D5
TILE_STAR       = $D7
TILE_ALERT      = $D9

CINE_LINE       = 190   ; cinematic letterbox scanline (normal view ends at 224)

; 3D View Dimensions (48x38 tiles = 384x304 px -> 128px H-scroll, 104px V-scroll)
VIEW_WT         = 48
VIEW_HT         = 38
VIEW_MAX_SX     = 128   ; 384 - 256
VIEW_MAX_SY     = 100   ; 304 - 204 (strictly inside 38-row render, zero wrap!)

; Game States (identical to Colossus Zero!)
STATE_INTRO        = 0
STATE_TITLE        = 1
STATE_SOUNDTEST    = 2
STATE_OVERWORLD    = 3
STATE_BOSS_CUTIN   = 4
STATE_PLATFORMER   = 5
STATE_BOSS_VICTORY = 6
STATE_DOSSIER      = 7
STATE_ENDING       = 8
STATE_BOSS_SELECT  = 9
STATE_GAMEOVER     = 10

START_LIVES     = 3
PILOT_OW_HP     = 3         ; Kael's health on foot in the overworld (icons)
OXY_SECONDS     = 60        ; air outside the mech

; Song IDs (10 Tracks)
SONG_OVERTURE    = 0
SONG_MARCH       = 1
SONG_HARDROCK    = 2
SONG_ACIDTECHNO  = 3
SONG_SKATEPUNK   = 4
SONG_VICTORY     = 5
SONG_PRISM_RAVE  = 6
SONG_PROG_ROCK   = 7
SONG_TRANCE_RAVE = 8
SONG_SPEEDMETAL  = 9

; SFX IDs
SFX_NONE         = 0
SFX_BLIP         = 1
SFX_MOVE         = 2
SFX_SELECT       = 3
SFX_SHOT         = 4
SFX_DASH         = 5
SFX_EXPLODE      = 6
SFX_COMPASS      = 7
SFX_EJECT        = 8
SFX_LANCE        = 9
SFX_SHIELD       = 10
SFX_POWER        = 11
SFX_ALARM        = 12

; Seal & Module Bits
SEAL_FERROMAW    = $01
SEAL_HYDROLITH   = $02
SEAL_MONOLITHK   = $04
SEAL_CHITINVEIL  = $08
SEAL_VEXOSIRIS   = $10
SEAL_SOLARIS     = $20
SEAL_LEVIATHAN   = $40
SEAL_KRAAL       = $80
MOD_MAGCLAW      = $01
MOD_HYDROJET     = $02

; =====================================================================
; ZERO PAGE ($00..$FF)
; =====================================================================
.segment "ZEROPAGE"
nmi_ready:      .res 1
frame_lo:       .res 1
frame_hi:       .res 1
game_state:     .res 1
sub_state:      .res 1
cur_bank_8000:  .res 1
cur_bank_A000:  .res 1
ow3d_active:    .res 1   ; 1 = MMC5 3D ExGrafix Overworld mode, 0 = 2D Cinema/Boss mode!
irq_stage:      .res 1
cur_chr_chunk:  .res 1   ; 0, 1, or 2 ($5130 quarter for current 3D room!)
ppu_ctrl_val:   .res 1
ppu_mask_val:   .res 1
scroll_x:       .res 1
scroll_y:       .res 1
hud_split_en:   .res 1
cam_x:          .res 1
pal_dirty:      .res 1
vram_len:       .res 1

pad1:           .res 1
pad1_prev:      .res 1
pad1_new:       .res 1

ptr0:           .res 2
ptr1:           .res 2
ptr2:           .res 2
tmp0:           .res 1
tmp1:           .res 1
tmp2:           .res 1
tmp3:           .res 1
tmp4:           .res 1
tmp5:           .res 1
tmp6:           .res 1
tmp7:           .res 1
loop_i:         .res 1
oam_ptr:        .res 1
rng_lo:         .res 1
rng_hi:         .res 1

; Cinema / Title / Soundtest / Dossier vars
cine_panel:     .res 1
cine_line:      .res 1
cine_col:       .res 1
cine_timer:     .res 1
cine_done:      .res 1
cine_txt_ptr:   .res 2
cine_pan_y:     .res 1
menu_cursor:    .res 1
snd_cursor:     .res 1
dossier_focus:  .res 1

; Persistent Quest & 3D Overworld State
ow_inited:      .res 1
ow_room:        .res 1   ; 0..8 (3x3 world grid, 4 = Ashen Hub)
mech_room:      .res 1   ; which room the Aegis Mech is parked in
ow_mode:        .res 1   ; 0 = In Aegis Mech, 1 = On-Foot Pilot Kael
seals_broken:   .res 1   ; bits 0..7 = Bosses 1..8 defeated!
final_defeated: .res 1   ; 1 = Boss 9 (Zorath-IX) defeated!
modules_owned:  .res 1
shrine_flags:   .res 1
max_mech_hp:    .res 1
max_pilot_hp:   .res 1
active_boss_id: .res 1

mech_x:         .res 1
mech_y:         .res 1
mech_dir:       .res 1   ; 0..31 world angle in 3D!
mech_hp:        .res 1
mech_boost:     .res 1
mech_dash_tmr:  .res 1
pilot_x:        .res 1
pilot_y:        .res 1
pilot_dir:      .res 1   ; 0..31 world angle in 3D!
pilot_hp:       .res 1
walk_anim:      .res 1
shoot_cd:       .res 1
invuln_tmr:     .res 1
compass_tmr:    .res 1
hud_dirty:      .res 1
boss1_seen:     .res 1

; Shared Active-Boss / Platformer Zero-Page (used ONLY in Boss states!)
pl_x_lo:        .res 1
pl_x_hi:        .res 1
pl_y:           .res 1
pl_vy_lo:       .res 1
pl_vy_hi:       .res 1
pl_dir:         .res 1
pl_ground:      .res 1
pl_ladder:      .res 1
pl_charge:      .res 1
pl_invuln:      .res 1
pl_shoot_cd:    .res 1
pl_anim:        .res 1
pl_hp:          .res 1

boss_hp:        .res 1
boss_phase:     .res 1
boss_state:     .res 1
boss_tmr:       .res 1
boss_dir:       .res 1
boss_hit_fl:    .res 1
fm_hx_lo:       .res 1
fm_hx_hi:       .res 1
fm_hy:          .res 1
fm_ty:          .res 1
fm_hist_idx:    .res 1

b_var0:         .res 1
b_var1:         .res 1
b_var2:         .res 1
b_var3:         .res 1
b_var4:         .res 1
b_var5:         .res 1
b_var6:         .res 1
b_var7:         .res 1
boss_sel_cursor:.res 1   ; 0..8 cursor on the Boss Select menu
boss_select_mode:.res 1  ; 1 = launched from Boss Select (return there after the battle)

; 3D Overworld Physics, Camera & Streaming ZP
; (ow_zp_base..ow_zp_end: Boss 9 borrows this range and puts it back afterwards)
ow_zp_base:
mech_x_sub:     .res 1
mech_y_sub:     .res 1
mech_z:         .res 1
mech_vz:        .res 1
mech_ground:    .res 1
pilot_x_sub:    .res 1
pilot_y_sub:    .res 1
pilot_z:        .res 1
pilot_vz:       .res 1
pilot_ground:   .res 1

cam_yaw:        .res 1   ; 0..31 (360-deg orbit!)
cam_free:       .res 1   ; 0=Follow Player, 1=Free-Cam Pan!
cam_rot_cd:     .res 1
select_used:    .res 1
cam_u:          .res 1   ; 0..128
cam_v:          .res 1   ; 0..104
cam_tx_prev:    .res 1
cam_ty_prev:    .res 1

ppu_sx:         .res 1   ; active HBlank scroll (latched ONLY in NMI!)
ppu_sy:         .res 1
split_v_lo:     .res 1
next_ppu_sx:    .res 1
next_ppu_sy:    .res 1
next_split_v:   .res 1

refresh_row:    .res 1   ; 0..25 during yaw refresh, $FF = idle
stream_rows_n:  .res 1   ; 0..3 rows staged
stream_col_en:  .res 1   ; 0..1 col staged
stream_col_ntx: .res 1
ex_flushed:     .res 1   ; atomic handshake between SL 224 ExRAM & VBlank NT!

spr_bank_mech:  .res 1
spr_bank_pilot: .res 1
spr_bank_h0:    .res 1
spr_bank_h1:    .res 1
spr_bank_h2:    .res 1

; 3D Math / Projection Scratch (shared cleanly with Boss Arena ZP when in Boss mode!)
mul_a:          .res 1
mul_b:          .res 1
acc_lo:         .res 1
acc_hi:         .res 1
proj_u_lo:      .res 1
proj_u_hi:      .res 1
proj_v_lo:      .res 1
proj_v_hi:      .res 1
proj_dep:       .res 1
proj_sx:        .res 1
proj_sy:        .res 1
proj_vis:       .res 1

; Cinematic camera (src/cinecam.s)
irq_bot_line:   .res 1   ; scanline of the bottom IRQ: 224, or CINE_LINE in cinematics
cine_mode:      .res 1   ; 0 = off, 1 = transition spin, 3 = intro (drives hook + NMI)
cine_in:        .res 1   ; armed spin-in for the next room load (CINE_CW/CCW/INTRO)
cine_dir:       .res 1
cine_left:      .res 1   ; 15-deg steps remaining
cine_yaw_end:   .res 1
cine_last:      .res 1   ; frame_lo when the per-frame hook last ran
cine_fr:        .res 1   ; frames since the last step
cine_pace:      .res 1
cine_skip:      .res 1
cine_rows:      .res 1   ; next staged row to flush (0/8/16), $FF = idle
cine_latch:     .res 1   ; NMI: take next_ppu_* scroll
cine_oam:       .res 1   ; NMI: oam_buf is complete
cine_bar:       .res 1   ; IRQ: redraw HUD divider
cine_base:      .res 1
cine_k:         .res 1
cine_jmp:       .res 2
cine_ptr:       .res 2
cine_tu:        .res 1
cine_tv:        .res 1
cine_h:         .res 2   ; intro altitude, 8.8 px
cine_drop:      .res 1
cine_land:      .res 1
cine_sx:        .res 1
cine_sy:        .res 1
cine_yl:        .res 1
cine_yh:        .res 1
cine_pose:      .res 1
cine_flip:      .res 1
cine_star:      .res 1

safe_x:         .res 1
safe_y:         .res 1
proj_fast:      .res 1   ; 1 = project_3d_point skips the depth calculation
proj_b_lo:      .res 1   ; canvas row of the point dropped to z = 10 (how near it is)
proj_b_hi:      .res 1

; Overworld enemies (src/enemies.s)
en_slot:        .res 1
en_dist:        .res 1
en_adx:         .res 1
en_ady:         .res 1
en_sgn:         .res 1
en_spd:         .res 1
en_blk:         .res 1
en_cell:        .res 1
en_vl:          .res 1
en_vh:          .res 1
en_t0:          .res 1
en_t1:          .res 1
en_t2:          .res 1
en_t3:          .res 1
pl_wx:          .res 1   ; controlled character's world position this frame
pl_wy:          .res 1
pl_wz:          .res 1
ow_calm:        .res 1   ; enemies ignore the player while > 0 (4-frame units)
ow_near:        .res 1   ; minimum spawn distance for the next room load
player_dead:    .res 1
arr_tmr:        .res 1   ; one foe on its way into this room (2-frame units, 0 = none)
arr_id:         .res 1
arr_edge:       .res 1
ow_zp_end:

; Audio Zero Page
aud_ptr:        .res 2
aud_tmp:        .res 1

; =====================================================================
; OAM SHADOW BUFFER ($0200..$02FF)
; =====================================================================
.segment "OAMBUF"
oam_buf:        .res 256

; =====================================================================
; MAIN RAM ($0300..$07FF)
; =====================================================================
.segment "BSS"
pal_buf:        .res 32
cine_pal:       .res 32  ; full-brightness palette during fades
cine_lo:        .res 24  ; staged row nametable addresses
cine_hi:        .res 24
vram_buf:       .res 112

; Audio state
aud_playing:    .res 1
aud_song:       .res 1
aud_speed:      .res 1
aud_tick_cnt:   .res 1
aud_ch_lo:      .res 4
aud_ch_hi:      .res 4
aud_ch_start_l: .res 4
aud_ch_start_h: .res 4
aud_ch_dur:     .res 4
aud_ch_inst:    .res 4
aud_ch_age:     .res 4
aud_ch_note:    .res 4
aud_ch_meter:   .res 4
sfx_id:         .res 1
sfx_tmr:        .res 1

; Overworld 3D Entities
MAX_BULLETS = 4
bul_act:        .res MAX_BULLETS
bul_x:          .res MAX_BULLETS
bul_y:          .res MAX_BULLETS
bul_z:          .res MAX_BULLETS
bul_dx:         .res MAX_BULLETS
bul_dy:         .res MAX_BULLETS
bul_tmr:        .res MAX_BULLETS
bul_pow:        .res MAX_BULLETS

MAX_ENEMIES = 3
MAX_HOUNDS  = 3
en_act:         .res MAX_ENEMIES
en_x:           .res MAX_ENEMIES
en_y:           .res MAX_ENEMIES
en_z:           .res MAX_ENEMIES
en_hp:          .res MAX_ENEMIES
en_dir:         .res MAX_ENEMIES
en_tmr:         .res MAX_ENEMIES
en_hit:         .res MAX_ENEMIES
en_walk:        .res MAX_ENEMIES
en_id:          .res MAX_ENEMIES ; roster index
en_type:        .res MAX_ENEMIES ; species = home room
en_st:          .res MAX_ENEMIES
en_cnt:         .res MAX_ENEMIES
en_xs:          .res MAX_ENEMIES
en_ys:          .res MAX_ENEMIES

NUM_FOES = 18
w_room:         .res NUM_FOES ; persistent roster (2 per biome)
w_hp:           .res NUM_FOES ; 0 = dead for the rest of the quest

MAX_EBUL = 4
eb_tmr:         .res MAX_EBUL
eb_x:           .res MAX_EBUL
eb_xs:          .res MAX_EBUL
eb_y:           .res MAX_EBUL
eb_ys:          .res MAX_EBUL
eb_z:           .res MAX_EBUL
eb_vxl:         .res MAX_EBUL
eb_vxh:         .res MAX_EBUL
eb_vyl:         .res MAX_EBUL
eb_vyh:         .res MAX_EBUL
eb_pow:         .res MAX_EBUL

MAX_FX = 2
fx_tmr:         .res MAX_FX
fx_x:           .res MAX_FX
fx_y:           .res MAX_FX
fx_z:           .res MAX_FX

; Shared Boss Arena RAM (identical to Colossus Zero!)
MAX_PBUL = 4
pb_act:         .res MAX_PBUL
pb_x_lo:        .res MAX_PBUL
pb_x_hi:        .res MAX_PBUL
pb_y:           .res MAX_PBUL
pb_dx:          .res MAX_PBUL
pb_dy:          .res MAX_PBUL
pb_pow:         .res MAX_PBUL

fm_hist_xlo:    .res 32
fm_hist_xhi:    .res 32
fm_hist_y:      .res 32

cr_state:       .res 2
cr_x_lo:        .res 2
cr_x_hi:        .res 2
cr_y:           .res 2
cr_tmr:         .res 2

MAX_HAZ = 4
haz_act:        .res MAX_HAZ
haz_type:       .res MAX_HAZ
haz_x_lo:       .res MAX_HAZ
haz_x_hi:       .res MAX_HAZ
haz_y:          .res MAX_HAZ
haz_dx:         .res MAX_HAZ
haz_dy:         .res MAX_HAZ

arena_grid:     .res 224
dan_act:        .res 16
dan_x:          .res 16
dan_y:          .res 16
dan_dx:         .res 16
dan_dy:         .res 16

; Quest state: untouched by every boss
lives:          .res 1
oxy:            .res 1   ; seconds of air left on foot
oxy_tk:         .res 1   ; frames into the current second
oxy_last:       .res 1   ; frame_lo at the last tick

; =====================================================================
; WRAM ($6000..$7FFF, 8 KiB) — Dedicated 3D Overworld Buffer!
; =====================================================================
.segment "WRAMBUF"
; $6000..$60FF: VBlank/SL224 3-row streaming staging
row_nt_buf:     .res 96     ; 3 x 32 NT tiles
row_ex_buf:     .res 96     ; 3 x 32 ExRAM bytes
col_nt_buf:     .res 32     ; 30-tile vertical NT col
col_ex_buf:     .res 32     ; 30-byte vertical ExRAM col

; $6100..$61FF: Row dest addrs, HUD lines & Z-sort actor scratch
row_nt_hi:      .res 4
row_nt_lo:      .res 4
row_ex_hi:      .res 4
row_ex_lo:      .res 4
hud_line1:      .res 32
hud_line2:      .res 32
MAX_ACTORS = 5
act_id:         .res MAX_ACTORS
act_dep:        .res MAX_ACTORS
act_sx:         .res MAX_ACTORS
act_sy:         .res MAX_ACTORS
act_u_lo:       .res MAX_ACTORS
act_u_hi:       .res MAX_ACTORS
act_v_lo:       .res MAX_ACTORS
act_v_hi:       .res MAX_ACTORS
act_sc:         .res MAX_ACTORS
act_pose:       .res MAX_ACTORS
act_flip:       .res MAX_ACTORS
act_shad_sy:    .res MAX_ACTORS
act_b_lo:       .res MAX_ACTORS
act_b_hi:       .res MAX_ACTORS
act_count:      .res 1
wram_pad1:      .res (256 - 16 - 64 - 71)

; $6200..$73CF (4,560 bytes): Decompressed Active 3D View (NT + ExRAM + Depth)!
VIEW_WRAM_NT    = $6200     ; 48 x 38 = 1,824 bytes ($6200..$691F)
VIEW_WRAM_EX    = $6920     ; 48 x 38 = 1,824 bytes ($6920..$703F)
VIEW_WRAM_DEP   = $7040     ; 24 x 38 =   912 bytes ($7040..$73CF), occlusion nibbles
view_wram_buf:  .res 4608   ; $6200..$73FF

; $7400..$79FF (1,536 bytes): Active Room 32x32 Heightmap + 32x32 Nibble Collision!
ROOM_WRAM_HMAP  = $7400     ; 1,024 bytes ($7400..$77FF)
ROOM_WRAM_COL   = $7800     ;   512 bytes ($7800..$79FF)
room_phys_buf:  .res 1536

; $7A00..$7FFF: cinematic camera staging, 24 rows x 32 columns
cine_nt:        .res 768
cine_ex:        .res 768
