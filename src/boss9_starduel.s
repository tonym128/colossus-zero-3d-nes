; =====================================================================
; COLOSSUS ZERO — FINAL BOSS 9: ZORATH-IX, "STAR DUEL" (BANK16 @ $8000)
; Star Control style inertial dogfight. Best of 3 rounds, one arena each:
;   Round 1  Vespera,       1 moon
;   Round 2  Vespera burns, 2 moons
;   Round 3  THE NULL RIFT, 2 fast moons, brutal gravity
;
; Kael's Strider (16x16, 12-16 HP) vs Zorath's eclipse form (32x32, 48 HP).
;   LEFT/RIGHT turn   UP thrust   DOWN snap 180   B fire   A shield
;   Raising the shield just before impact PARRIES shots into seekers.
;
; The 256x192 world wraps on both axes. Positions and velocities are 8.8.
; Angles are 0..15 clockwise from "up"; vx = S*sin[a], vy = S*sin[a+12].
; Art, arenas and tables come from tools/starduel_art.py.
; =====================================================================

; ---------------------------------------------------------------- tuning
B9_MAX_HP   = 48
SD_ENERGY   = 64            ; full shield battery
SD_RAGE_HP  = 16            ; Zorath enrages below this
SD_PARRY    = 12            ; frames after raising the shield that reflect shots

NPB = 7                     ; player bullet slots 0..6
NB  = 19                    ; enemy bullet slots 7..18
NFX = 8

BT_PULSE   = 1              ; types 1..4 belong to Kael
BT_SPREAD  = 2
BT_LANCE   = 3
BT_SEEKER  = 4
BT_GATLING = 5              ; types 5..8 belong to Zorath
BT_PLASMA  = 6
BT_MISSILE = 7
BT_SHARD   = 8

ST_INTRO = 0
ST_FIGHT = 1
ST_KO    = 2

HUD_PHP  = $01
HUD_EHP  = $02
HUD_WPN  = $04
HUD_TOP  = $08
HUD_MSG  = $10
HUD_HINT = $20
HUD_HNT2 = $40
HUD_EN   = $80

; ---------------------------------------------------------------- state
; Not enough zero page for a private block, so these overlay the 3D overworld's
; own variables (ow_zp_base..ow_zp_end); sd_zp_save/sd_zp_restore swap them.
sd_pwins    = ow_zp_base + 0          ; match score (survives between rounds)
sd_ewins    = ow_zp_base + 1
sd_oamst    = ow_zp_base + 2
sd_round_zp = ow_zp_base + 3                ; --- everything below is cleared every round ---
; Ships: index 0 = Kael, 1 = Zorath. Y axis arrays sit 4 bytes after X axis.
sh_xl       = ow_zp_base + 3
sh_x        = ow_zp_base + 5
sh_yl       = ow_zp_base + 7
sh_y        = ow_zp_base + 9
sh_vxl      = ow_zp_base + 11
sh_vxh      = ow_zp_base + 13
sh_vyl      = ow_zp_base + 15
sh_vyh      = ow_zp_base + 17
sh_ang      = ow_zp_base + 19
sh_inv      = ow_zp_base + 21
sh_shield   = ow_zp_base + 23
sh_thr      = ow_zp_base + 25
sh_turn     = ow_zp_base + 27
sd_max_hp   = ow_zp_base + 29
sd_energy   = ow_zp_base + 30
sd_parry    = ow_zp_base + 31
sd_over     = ow_zp_base + 32          ; overshield timer
sd_wpn      = ow_zp_base + 33          ; 0 pulse, 1 spread, 2 lance, 3 seeker
sd_ammo     = ow_zp_base + 34
; Zorath brain
e_ang       = ow_zp_base + 35          ; bearing Zorath -> Kael
e_dist      = ow_zp_base + 36
e_gat       = ow_zp_base + 37
e_burst     = ow_zp_base + 38
e_plas      = ow_zp_base + 39
e_chg       = ow_zp_base + 40
e_msl       = ow_zp_base + 41
e_nova      = ow_zp_base + 42
e_dash      = ow_zp_base + 43
e_dashcd    = ow_zp_base + 44
e_acc       = ow_zp_base + 45
e_shcd      = ow_zp_base + 46
; World
mo_n        = ow_zp_base + 47          ; moon count
mo_ph       = ow_zp_base + 48          ; orbit phase (moon 1 is opposite moon 0)
mo_phl      = ow_zp_base + 49
mo_x        = ow_zp_base + 50
mo_y        = ow_zp_base + 52
pk_type     = ow_zp_base + 54          ; weapon capsule: 0 none, else 1..5
pk_x        = ow_zp_base + 55
pk_y        = ow_zp_base + 56
pk_tmr      = ow_zp_base + 57
pk_next     = ow_zp_base + 58
sd_shake    = ow_zp_base + 59
sd_flash    = ow_zp_base + 60
sd_msg      = ow_zp_base + 61
sd_msgt     = ow_zp_base + 62
sd_hint     = ow_zp_base + 63          ; 0 = show hints, 1 = blank them
sd_hide     = ow_zp_base + 64          ; ship + 1 that has been destroyed
sd_loser    = ow_zp_base + 65
sd_round_zp_end = ow_zp_base + 66
; Scratch
sd_gp       = ow_zp_base + 66          ; gravity table for ships
sd_gp4      = ow_zp_base + 68          ; gravity table for bullets
sd_oam      = ow_zp_base + 70
sd_oamn     = ow_zp_base + 71
v_x0        = ow_zp_base + 72
v_y0        = ow_zp_base + 73
v_x1        = ow_zp_base + 74
v_y1        = ow_zp_base + 75
v_ax        = ow_zp_base + 76
v_ay        = ow_zp_base + 77
v_sg        = ow_zp_base + 78
v_dist      = ow_zp_base + 79
v_ang       = ow_zp_base + 80
s_x         = ow_zp_base + 81
s_y         = ow_zp_base + 82
s_t         = ow_zp_base + 83
s_a         = ow_zp_base + 84
s_dmg       = ow_zp_base + 85
s_i         = ow_zp_base + 86
s_j         = ow_zp_base + 87
s_flip      = ow_zp_base + 88
s_sx        = ow_zp_base + 89
SD_ZP_SIZE  = 90
.assert SD_ZP_SIZE <= ow_zp_end - ow_zp_base, error, "Star Duel overflows the overworld zero page"
sd_zp_bak   = view_wram_buf       ; the 3D view is rebuilt on the way back

; Bullets live in the shared arena RAM
bu_t    = arena_grid
bu_life = arena_grid + NB
bu_xl   = arena_grid + NB*2
bu_x    = arena_grid + NB*3
bu_yl   = arena_grid + NB*4
bu_y    = arena_grid + NB*5
bu_vxl  = arena_grid + NB*6
bu_vxh  = arena_grid + NB*7
bu_vyl  = arena_grid + NB*8
bu_vyh  = arena_grid + NB*9
bu_ang  = arena_grid + NB*10
.assert NB*11 <= 224, error, "bullets overflow arena_grid"
ef_t    = dan_act
ef_x    = dan_x
ef_y    = dan_y
ef_k    = dan_dx            ; 0 spark, 1 explosion

.segment "BANK16"
.include "gen/starduel_tables.inc"

; =====================================================================
; MATCH / ROUND SETUP
; =====================================================================
; Swap the overworld's zero page out to WRAM and back
sd_zp_save:
    ldx #SD_ZP_SIZE-1
@lp:
    lda ow_zp_base,x
    sta sd_zp_bak,x
    dex
    bpl @lp
    rts
sd_zp_restore:
    ldx #SD_ZP_SIZE-1
@lp:
    lda sd_zp_bak,x
    sta ow_zp_base,x
    dex
    bpl @lp
    rts

b9_init:
    jsr sd_zp_save
    lda #$00
    sta sd_pwins
    sta sd_ewins
    sta sd_oamst            ; must stay a multiple of 4 (this byte was mech_z)
    sta boss_phase          ; round index 0..2
    lda #SONG_SPEEDMETAL
    jsr call_audio_play_song

sd_load_round:
    lda #$00
    sta hud_split_en
    sta scroll_x
    sta scroll_y
    jsr ppu_off
    jsr clear_nametable_1
    lda #BANK_STARDUEL
    jsr bank_select_A000
    ; Arena + ship art is bank-switched from CHR-ROM, $2000: arena
    jsr mmc5_enter_2d_mode
    lda boss_phase
    asl a
    clc
    adc boss_phase
    tax
    lda #CHR_2D_FONT
    sta MMC5_CHR_SP0
    sta MMC5_CHR_BG0
    lda sd_chr_bg,x
    sta MMC5_CHR_SP1
    sta MMC5_CHR_BG1
    lda sd_chr_bg+1,x
    sta MMC5_CHR_SP2
    sta MMC5_CHR_BG2
    lda sd_chr_bg+2,x
    sta MMC5_CHR_SP3
    sta MMC5_CHR_BG3
    ldx #$03
@spr:
    lda sd_chr_spr,x
    sta MMC5_CHR_SP4,x
    dex
    bpl @spr
    ldx boss_phase
    lda sd_nt_lo,x
    ldy sd_nt_hi,x
    ldx #$20
    jsr sd_unpack

    ldx #31
@pal:
    lda sd_pals,x
    sta pal_buf,x
    dex
    bpl @pal
    lda boss_phase
    asl a
    asl a
    tay
    ldx #$00
@pp:
    lda sd_planet_pals,y
    sta pal_buf+4,x
    iny
    inx
    cpx #$04
    bne @pp

    ; Clear per-round state
    lda #$00
    ldx #(sd_round_zp_end - sd_round_zp - 1)
@cz:
    sta sd_round_zp,x
    dex
    bpl @cz
    ldx #$00
@cb:
    sta arena_grid,x
    inx
    cpx #NB*11
    bne @cb
    ldx #NFX-1
@cf:
    sta ef_t,x
    dex
    bpl @cf
    sta boss_hit_fl
    sta boss_state
    sta pl_shoot_cd

    ; Gravity rows for this arena
    ldx boss_phase
    lda sd_grav_lo,x
    sta sd_gp
    lda sd_grav_hi,x
    sta sd_gp+1
    lda sd_grav4_lo,x
    sta sd_gp4
    lda sd_grav4_hi,x
    sta sd_gp4+1
    lda sd_moons,x
    sta mo_n

    ; Ships face off across the planet
    lda #36
    sta sh_x+0
    lda #220
    sta sh_x+1
    lda #PLANET_Y
    sta sh_y+0
    sta sh_y+1
    lda #$04
    sta sh_ang+0
    lda #12
    sta sh_ang+1
    lda #B9_MAX_HP
    sta boss_hp
    lda max_pilot_hp
    bne @mh
    lda #$06
@mh:
    asl a
    cmp #17
    bcc @mhok
    lda #16
@mhok:
    sta sd_max_hp
    sta pl_hp
    lda #SD_ENERGY
    sta sd_energy
    lda #$01
    sta sh_turn+1
    lda #60
    sta e_gat
    lda #90
    sta e_plas
    lda #80
    sta e_msl
    lda #100
    sta e_dashcd
    sta e_nova
    lda #80
    sta pk_next
    lda #$40                ; moons start above/below, clear of both ships
    sta mo_ph

    lda #110
    sta boss_tmr
    ldx boss_phase
    lda sd_round_msg,x
    sta sd_msg
    lda #(HUD_PHP|HUD_EHP|HUD_WPN|HUD_TOP|HUD_MSG|HUD_HINT|HUD_HNT2|HUD_EN)
    sta hud_dirty
    jsr sd_moons_move
    jsr clear_oam
    jmp ppu_on

; A/Y = RLE stream, X = PPU page
sd_unpack:
    sta ptr0
    sty ptr0+1
    lda PPUSTATUS
    stx PPUADDR
    lda #$00
    sta PPUADDR
    jmp rle_to_ppu

; =====================================================================
; FRAME TICK
; =====================================================================
b9_tick:
    lda boss_state
    beq sd_intro
    cmp #ST_KO
    beq sd_ko_tick
    jsr sd_player
    jsr sd_enemy
    jsr sd_ships
    jsr sd_bullets
    jsr sd_pickup
sd_common:
    lda boss_state          ; moons hold still until the round starts
    beq @held
    jsr sd_moons_move
@held:
    jsr sd_effects
    jsr sd_hud
    jmp sd_draw

sd_intro:
    dec boss_tmr
    beq @go
    lda boss_tmr
    cmp #36
    bne sd_common
    lda #MSG_FIGHT
    jsr sd_say
    lda #SFX_ALARM
    jsr sd_sfx
    jmp sd_common
@go:
    lda #ST_FIGHT
    sta boss_state
    lda #$01
    sta sd_hint
    lda hud_dirty
    ora #(HUD_HINT|HUD_HNT2)
    sta hud_dirty
    jmp sd_common

; Knock-out: slow motion, rolling explosions, then the hull goes.
sd_ko_tick:
    dec boss_tmr
    bne @run
    lda sd_pwins
    cmp #$02
    bcs @won
    lda sd_ewins
    cmp #$02
    bcs @lost
    inc boss_phase
    jmp sd_load_round
@won:
    lda #$00
    sta scroll_x
    sta scroll_y
    jsr sd_zp_restore
    jmp boss_finish_victory
@lost:
    lda #$00
    sta scroll_x
    sta scroll_y
    jsr sd_zp_restore
    jmp boss_finish_defeat
@run:
    lda frame_lo
    and #$03
    bne @slow
    ldx #$01
@mv:
    jsr sd_move_ship
    dex
    bpl @mv
@slow:
    ldy sd_loser
    lda boss_tmr
    cmp #70
    beq @burst
    bcc @done
    and #$07
    bne @done
    jsr sd_rand
    and #$1F
    sec
    sbc #$10
    clc
    adc sh_x,y
    sta s_x
    lda rng_hi
    and #$1F
    sec
    sbc #$10
    clc
    adc sh_y,y
    sta s_y
    lda #$01
    jsr sd_fx
    lda #$06
    sta sd_shake
    lda #SFX_EXPLODE
    jsr sd_sfx
@done:
    jmp sd_common
@burst:
    iny
    sty sd_hide
    dey
    lda #$05
    sta sd_flash
    lda #30
    sta sd_shake
    lda #SFX_EXPLODE
    jsr sd_sfx
    ; Ring of eight explosions
    ldx #14
@rg:
    lda sd_ring_l,x
    clc
    adc sh_x,y
    sta s_x
    txa
    clc
    adc #12
    and #15
    sta s_i
    stx s_sx
    ldx s_i
    lda sd_ring_l,x
    clc
    adc sh_y,y
    sta s_y
    lda #$01
    jsr sd_fx
    ldx s_sx
    dex
    dex
    bpl @rg
    jmp sd_common

; X = loser (0 Kael, 1 Zorath)
sd_ko:
    lda boss_state
    cmp #ST_FIGHT
    bne @x
    stx sd_loser
    lda #ST_KO
    sta boss_state
    lda #160
    sta boss_tmr
    lda #$00
    sta sh_shield+0
    sta sh_shield+1
    sta sh_thr+0
    sta sh_thr+1
    sta sd_over
    sta e_chg
    sta e_dash
    sta pk_type
    ldy #NB-1
@cb:
    sta bu_t,y
    dey
    bpl @cb
    lda hud_dirty
    ora #HUD_TOP
    sta hud_dirty
    cpx #$00
    beq @kael
    inc sd_pwins
    lda sd_pwins
    cmp #$02
    lda #MSG_EDOWN
    bcc @say
    lda #MSG_WIN
    bne @say
@kael:
    inc sd_ewins
    lda sd_ewins
    cmp #$02
    lda #MSG_PDOWN
    bcc @say
    lda #MSG_LOSE
@say:
    jsr sd_say
    lda #$00
    sta sd_msgt             ; hold the banner until the round changes
@x: rts

; =====================================================================
; KAEL
; =====================================================================
sd_player:
    lda pl_shoot_cd
    beq @nc
    dec pl_shoot_cd
@nc:
    lda sd_parry
    beq @np
    dec sd_parry
@np:
    lda sd_over
    beq @no
    dec sd_over
@no:
    ; --- Turn: instant first step, then one step every 3 frames
    lda pad1
    and #(BTN_LEFT|BTN_RIGHT)
    beq @flip
    lda pad1_new
    and #(BTN_LEFT|BTN_RIGHT)
    bne @first
    dec sh_turn+0
    bne @flip
    lda #$03
    bne @step
@first:
    lda #$05
@step:
    sta sh_turn+0
    lda pad1
    and #BTN_LEFT
    beq @rt
    dec sh_ang+0
    jmp @tk
@rt:
    inc sh_ang+0
@tk:
    lda sh_ang+0
    and #15
    sta sh_ang+0
@flip:
    lda pad1_new
    and #BTN_DOWN
    beq @thr
    lda sh_ang+0
    eor #$08
    sta sh_ang+0
    lda #SFX_MOVE
    jsr sd_sfx
@thr:
    lda #$00
    sta sh_thr+0
    lda pad1
    and #BTN_UP
    beq @shield
    inc sh_thr+0
    ldx #$00
    lda #SPD_PLAYER
    ldy #$04
    jsr sd_thrust

    ; --- Shield
@shield:
    lda sh_shield+0
    bne @up
    lda pad1_new
    and #BTN_A
    beq @regen
    lda sd_energy
    cmp #$08
    bcc @regen
    lda #$01
    sta sh_shield+0
    lda #SD_PARRY
    sta sd_parry
    lda #SFX_SHIELD
    jsr sd_sfx
    jmp @fire
@up:
    lda pad1
    and #BTN_A
    beq @drop
    lda frame_lo
    and #$01
    bne @fire
    lda #$01
    jsr sd_drain
    lda sd_energy
    bne @fire
@drop:
    lda #$00
    sta sh_shield+0
    beq @fire
@regen:
    lda frame_lo
    and #$07
    cmp #$05
    bne @fire
    lda sd_energy
    cmp #SD_ENERGY
    bcs @fire
    inc sd_energy
    lda hud_dirty
    ora #HUD_EN
    sta hud_dirty

    ; --- Guns (locked while the shield is up; an overshield is not)
@fire:
    lda pad1
    and #BTN_B
    beq @low
    lda pl_shoot_cd
    ora sh_shield+0
    bne @low
    jsr sd_player_fire
@low:
    ; Hull-critical klaxon
    lda pl_hp
    cmp #$04
    bcs @x
    lda frame_lo
    and #$3F
    bne @x
    lda #SFX_ALARM
    jsr sd_sfx
@x: rts

; A = battery units to burn
sd_drain:
    sta s_dmg
    lda sd_energy
    sec
    sbc s_dmg
    bcs @ok
    lda #$00
@ok:
    sta sd_energy
    lda hud_dirty
    ora #HUD_EN
    sta hud_dirty
    rts

sd_player_fire:
    ldy sd_wpn
    lda sd_wpn_cd,y
    sta pl_shoot_cd
    lda sd_wpn_type,y
    sta s_t
    lda sh_ang+0
    sta s_a
    ; Muzzle at the ship's nose
    ldx sh_ang+0
    lda sh_x+0
    clc
    adc sd_tail_s,x
    sta s_x
    lda sd_cos,x
    tax
    lda sh_y+0
    clc
    adc sd_tail_s,x
    sta s_y
    jsr sd_spawn
    lda sd_wpn
    beq @snd
    cmp #$01
    bne @ammo
    ldx #$01                ; spread: two wing shots
@sp:
    lda sh_ang+0
    clc
    adc sd_spread_off,x
    and #15
    sta s_a
    stx s_j
    jsr sd_spawn
    ldx s_j
    dex
    bpl @sp
@ammo:
    lda hud_dirty
    ora #HUD_WPN
    sta hud_dirty
    ldy sd_wpn
    dec sd_ammo
    bne @sndy
    lda #$00
    sta sd_wpn
@sndy:
    lda sd_wpn_sfx,y
    jmp sd_sfx
@snd:
    lda #SFX_SHOT
    jmp sd_sfx

; =====================================================================
; ZORATH-IX
; =====================================================================
sd_enemy:
    lda boss_hit_fl
    beq @nh
    dec boss_hit_fl
@nh:
    lda sh_shield+1
    beq @ns
    dec sh_shield+1
@ns:
    lda frame_lo
    lsr a
    bcc @odd
    ; Slow timers run every other frame
    lda e_shcd
    beq @t1
    dec e_shcd
@t1:
    lda e_msl
    beq @t2
    dec e_msl
@t2:
    lda e_nova
    beq @t3
    dec e_nova
@t3:
    lda e_dashcd
    beq @t4
    dec e_dashcd
@t4:
    ; Rage: gun timers tick 50% faster
    lda boss_hp
    cmp #SD_RAGE_HP
    bcs @odd
    lda e_gat
    cmp #$02
    bcc @t5
    dec e_gat
@t5:
    lda e_plas
    cmp #$02
    bcc @odd
    dec e_plas
@odd:
    ; --- Bearing to Kael
    ldx #$01
    jsr sd_from_ship
    lda sh_x+0
    sta v_x1
    lda sh_y+0
    sta v_y1
    jsr sd_vec
    lda v_dist
    sta e_dist
    jsr sd_vec_ang
    sta e_ang
    sta s_a                 ; desired heading

    ; --- Steer. Veer round the gravity well rather than through it.
    dec sh_turn+1
    bne @steered
    ldy boss_phase
    lda sd_e_turn,y
    sta sh_turn+1
    lda #PLANET_X
    sta v_x1
    lda #PLANET_Y
    sta v_y1
    jsr sd_vec
    ldy boss_phase
    lda v_dist
    cmp sd_e_veer,y
    bcs @turn
    jsr sd_vec_ang
    sta s_t
    ldy boss_phase
    lda v_dist
    cmp sd_e_deep,y
    lda s_t                 ; carry survives
    bcs @skirt
    eor #$08                ; too deep: burn straight out
    sta s_a
    jmp @turn
@skirt:
    sta s_t
    lda s_a
    sec
    sbc s_t
    clc
    adc #$03
    and #15
    cmp #$07
    bcs @turn               ; not heading at the planet
    cmp #$03
    lda #$05                ; pass on whichever side is nearer
    bcs @side
    lda #$0B
@side:
    clc
    adc s_t
    and #15
    sta s_a
@turn:
    lda s_a
    sec
    sbc sh_ang+1
    and #15
    beq @steered
    cmp #$08
    bcs @ccw
    inc sh_ang+1
    bne @wr
@ccw:
    dec sh_ang+1
@wr:
    lda sh_ang+1
    and #15
    sta sh_ang+1
@steered:
    ; --- Engines: ramming burn > cruise > coast when close
    lda #$00
    sta sh_thr+1
    lda e_dash
    beq @cruise
    dec e_dash
    lda #$02
    sta sh_thr+1
    ldx #$01
    lda #SPD_BOOST
    ldy #$04
    jsr sd_thrust
    jmp @guns
@cruise:
    lda e_dist
    cmp #52
    bcs @burn
    lda frame_lo
    and #$40
    beq @dash
@burn:
    inc sh_thr+1
    ldx #$01
    lda #SPD_ENEMY
    ldy #$05
    jsr sd_thrust
@dash:
    lda e_dashcd
    bne @guns
    lda e_dist
    cmp #48
    bcc @guns
    jsr sd_e_facing
    bcs @guns
    ldy boss_phase
    lda sd_e_dashcd,y
    sta e_dashcd
    lda #44
    sta e_dash
    lda #SFX_ALARM
    jsr sd_sfx

    ; --- Gatling bursts, aimed at Kael
@guns:
    ldx #$01
    jsr sd_from_ship
    lda v_x0
    sta s_x
    lda v_y0
    sta s_y
    dec e_gat
    bne @plasma
    lda e_burst
    bne @shoot
    lda boss_phase
    clc
    adc #$03
    sta e_burst
@shoot:
    jsr sd_rand
    and #$03
    tay
    lda e_ang
    clc
    adc sd_jitter,y
    and #15
    sta s_a
    lda #BT_GATLING
    sta s_t
    jsr sd_spawn_hull
    lda #SFX_SHOT
    jsr sd_sfx
    lda #$08
    dec e_burst
    bne @gset
    ldy boss_phase
    lda sd_e_gat,y
@gset:
    sta e_gat

    ; --- Spinal plasma cannon: charges visibly, then fires along the hull
@plasma:
    lda e_chg
    beq @pwait
    dec e_chg
    bne @missile
    ldy boss_phase
    lda sd_e_plas,y
    sta e_plas
    lda #BT_PLASMA
    sta s_t
    lda sh_ang+1
    sta s_a
    jsr sd_spawn_hull
    lda boss_phase
    cmp #$02
    bne @pboom
    ldx #$01
@pfan:
    lda sh_ang+1
    clc
    adc sd_spread_off,x
    and #15
    sta s_a
    stx s_j
    jsr sd_spawn_hull
    ldx s_j
    dex
    bpl @pfan
@pboom:
    lda #SFX_LANCE
    jsr sd_sfx
    jmp @missile
@pwait:
    dec e_plas
    bne @missile
    inc e_plas              ; hold until the nose comes round
    jsr sd_e_facing
    bcs @missile
    lda #28
    sta e_chg
    lda #SFX_COMPASS
    jsr sd_sfx

    ; --- Homing missiles from the side pods
@missile:
    lda e_msl
    bne @nova
    ldy boss_phase
    lda sd_e_msl,y
    sta e_msl
    lda #BT_MISSILE
    sta s_t
    lda sh_ang+1
    clc
    adc #$04
    and #15
    sta s_a
    jsr sd_spawn_hull
    lda boss_phase
    beq @msnd
    lda sh_ang+1
    clc
    adc #$0C
    and #15
    sta s_a
    jsr sd_spawn_hull
@msnd:
    lda #SFX_DASH
    jsr sd_sfx

    ; --- Enraged: radial shard nova
@nova:
    lda boss_hp
    cmp #SD_RAGE_HP
    bcs @shld
    lda e_nova
    bne @shld
    lda #85
    sta e_nova
    lda #BT_SHARD
    sta s_t
    lda #14
    sta s_a
@nv:
    jsr sd_spawn_hull
    dec s_a
    dec s_a
    bpl @nv
    lda #$08
    sta sd_shake
    lda #SFX_EXPLODE
    jsr sd_sfx

    ; --- Deflector: pops after soaking enough damage
@shld:
    lda e_shcd
    bne @x
    ldy boss_phase
    lda e_acc
    cmp sd_e_acc,y
    bcc @x
    lda #$00
    sta e_acc
    lda #130
    sta e_shcd
    lda sd_e_shld,y
    sta sh_shield+1
    lda #SFX_SHIELD
    jsr sd_sfx
@x: rts

; Carry clear if the dreadnought's nose points within 1 step of Kael
sd_e_facing:
    lda e_ang
    sec
    sbc sh_ang+1
    clc
    adc #$01
    and #15
    cmp #$03
    rts

; Spawn s_t at angle s_a from Zorath's hull edge
sd_spawn_hull:
    ldx s_a
    lda sh_x+1
    clc
    adc sd_nose,x
    sta s_x
    lda sd_cos,x
    tax
    lda sh_y+1
    clc
    adc sd_nose,x
    jsr sd_wrap_y
    sta s_y
    jmp sd_spawn

; =====================================================================
; SHIP PHYSICS
; =====================================================================
sd_ships:
    ldx #$01
@lp:
    lda sh_inv,x
    beq @ni
    dec sh_inv,x
@ni:
    jsr sd_ship_gravity
    ldx s_sx
    jsr sd_clamp
    inx
    inx
    inx
    inx
    jsr sd_clamp
    ldx s_sx
    jsr sd_move_ship
    dex
    bpl @lp

    ; --- Ship vs ship
    ldx #$01
    jsr sd_from_ship
    lda sh_x+0
    sta v_x1
    lda sh_y+0
    sta v_y1
    jsr sd_vec
    lda v_dist
    cmp #21
    bcc @ram
    rts
@ram:
    jsr sd_vec_ang
    sta s_a
    ldx #$00
    lda #SPD_BOOST
    jsr sd_set_vel
    lda s_a
    eor #$08
    sta s_a
    ldx #$01
    lda #SPD_ENEMY
    jsr sd_set_vel
    lda sh_inv+1
    bne @me
    lda #30
    sta sh_inv+1
    lda #$01                ; shield bash hits back hard
    ldy sh_shield+0
    bne @bash
    ldy sd_over
    beq @eh
@bash:
    lda #$04
@eh:
    jsr sd_hurt_enemy
@me:
    lda #$02
    ldy e_dash
    beq @pd
    lda #$03
@pd:
    jmp sd_hurt_player

; X = ship. Planet + moon gravity and collisions. Leaves X in s_sx.
sd_ship_gravity:
    stx s_sx
    jsr sd_from_ship
    lda #PLANET_X
    sta v_x1
    lda #PLANET_Y
    sta v_y1
    jsr sd_vec
    jsr sd_vec_ang
    sta v_ang
    ldx s_sx
    beq @pull
    lda frame_lo            ; the dreadnought is heavy: half pull
    lsr a
    bcc @hit
@pull:
    lda sd_gp
    sta ptr0
    lda sd_gp+1
    sta ptr0+1
    jsr sd_pull_ship
@hit:
    ldy boss_phase
    cpy #$02
    beq @hole
    lda v_dist
    cmp sd_ship_rp,x
    bcs @moons
    lda #$01
    jsr sd_crash
    jmp @moons
@hole:
    lda v_dist
    cmp sd_ship_rh,x
    bcs @moons
    jmp sd_swallow

@moons:
    ldy mo_n
@ml:
    dey
    bmi @x
    sty s_i
    lda mo_x,y
    sta v_x1
    lda mo_y,y
    sta v_y1
    jsr sd_vec
    lda v_dist
    cmp #40
    bcs @mn
    jsr sd_vec_ang
    sta v_ang
    lda #<sd_moong
    sta ptr0
    lda #>sd_moong
    sta ptr0+1
    ldx s_sx
    lda v_dist
    pha
    lda #$00
    sta v_dist              ; single-band table
    jsr sd_pull_ship
    pla
    cmp sd_ship_rm,x
    bcs @mn
    lda sd_moon_dmg,x       ; the dreadnought shrugs moons off
    jsr sd_crash
@mn:
    ldy s_i
    jmp @ml
@x: rts

; Ship X bounces off whatever lies at bearing v_ang and takes A damage
sd_crash:
    sta s_dmg
    lda v_ang
    eor #$08
    sta s_a
    lda #SPD_BOUNCE
    jsr sd_set_vel
    lda s_dmg
    beq @x
    ldx s_sx
    beq @p
    ldy sh_inv+1
    bne @x
    ldy #40
    sty sh_inv+1
    jsr sd_hurt_enemy
    ldx s_sx
@x: rts
@p:
    jsr sd_hurt_player
    ldx s_sx
    rts

; Ship X fell into the black hole: spat out at the rim of space
sd_swallow:
    lda sh_x,x
    sta s_x
    lda sh_y,x
    sta s_y
    lda #$01
    jsr sd_fx
    jsr sd_rand
    and #$03
    tay
    ldx s_sx
    lda sd_warp_x,y
    sta sh_x,x
    sta s_x
    lda sd_warp_y,y
    sta sh_y,x
    sta s_y
    lda #$00
    sta sh_vxl,x
    sta sh_vxh,x
    sta sh_vyl,x
    sta sh_vyh,x
    sta e_dash
    lda #$01
    jsr sd_fx
    lda #$04
    sta sd_flash
    ldx s_sx
    beq @p
    lda #$04
    jmp sd_hurt_enemy
@p:
    lda #$00                ; no shield saves you from this one
    sta sh_shield+0
    lda #$03
    jmp sd_hurt_player

; Add table (ptr0)[band*16 + v_ang] to ship X's velocity
sd_pull_ship:
    lda v_dist
    cmp #96
    bcs @x
    and #$F0
    sta s_t
    ora v_ang
    tay
    jsr @axis
    lda v_ang
    tay
    lda sd_cos,y
    ora s_t
    tay
    inx
    inx
    inx
    inx
    jsr @axis
    dex
    dex
    dex
    dex
@x: rts
@axis:
    lda (ptr0),y
    bmi @neg
    clc
    adc sh_vxl,x
    sta sh_vxl,x
    bcc @ax
    inc sh_vxh,x
@ax:
    rts
@neg:
    clc
    adc sh_vxl,x
    sta sh_vxl,x
    bcs @ax
    dec sh_vxh,x
    rts

; Velocity axis X (ship, or ship+4 for Y) limited to +-4 px/frame
sd_clamp:
    lda sh_vxh,x
    bmi @n
    cmp #$04
    bcc @x
    lda #$03
    sta sh_vxh,x
@x: rts
@n: cmp #$FC
    bcs @x
    lda #$FC
    sta sh_vxh,x
    rts

; Ship X eases toward (speed table A at its heading) by 1/2^Y
sd_thrust:
    sty tmp4
    sta s_t
    ora sh_ang,x
    tay
    jsr @axis
    ldy sh_ang,x
    lda sd_cos,y
    ora s_t
    tay
    inx
    inx
    inx
    inx
    jsr @axis
    dex
    dex
    dex
    dex
    rts
@axis:
    lda sd_spd_lo,y
    sec
    sbc sh_vxl,x
    sta tmp0
    lda sd_spd_hi,y
    sbc sh_vxh,x
    sta tmp1
    ldy tmp4
@sh:
    lda tmp1
    cmp #$80
    ror tmp1
    ror tmp0
    dey
    bne @sh
    lda sh_vxl,x
    clc
    adc tmp0
    sta sh_vxl,x
    lda sh_vxh,x
    adc tmp1
    sta sh_vxh,x
    rts

; Ship X velocity = speed table A at angle s_a
sd_set_vel:
    sta s_t
    ora s_a
    tay
    lda sd_spd_lo,y
    sta sh_vxl,x
    lda sd_spd_hi,y
    sta sh_vxh,x
    ldy s_a
    lda sd_cos,y
    ora s_t
    tay
    lda sd_spd_lo,y
    sta sh_vyl,x
    lda sd_spd_hi,y
    sta sh_vyh,x
    rts

sd_move_ship:
    lda sh_xl,x
    clc
    adc sh_vxl,x
    sta sh_xl,x
    lda sh_x,x
    adc sh_vxh,x
    sta sh_x,x
    lda sh_yl,x
    clc
    adc sh_vyl,x
    sta sh_yl,x
    lda sh_y,x
    adc sh_vyh,x
    jsr sd_wrap_y
    sta sh_y,x
    rts

; A = world Y -> wrapped into WORLD_TOP..WORLD_TOP+WORLD_H-1
sd_wrap_y:
    cmp #WORLD_TOP
    bcs @hi
    adc #WORLD_H            ; carry is clear
    rts
@hi:
    cmp #(WORLD_TOP+WORLD_H)
    bcc @x
    sbc #WORLD_H            ; carry is set
@x: rts

sd_from_ship:
    lda sh_x,x
    sta v_x0
    lda sh_y,x
    sta v_y0
    rts

; =====================================================================
; VECTORS ON THE TORUS
; =====================================================================
; (v_x0,v_y0) -> (v_x1,v_y1): v_ax, v_ay, v_sg (1 = left, 2 = up), v_dist
sd_vec:
    lda #$00
    sta v_sg
    lda v_x1
    sec
    sbc v_x0
    bpl @xp
    eor #$FF
    clc
    adc #$01
    inc v_sg
@xp:
    sta v_ax
    lda v_y1
    sec
    sbc v_y0
    bcs @yp
    eor #$FF
    adc #$01                ; carry is clear
    cmp #(WORLD_H/2+1)
    bcc @up
    sta v_ay
    lda #WORLD_H            ; shorter the other way round
    sec
    sbc v_ay
    jmp @ys
@yp:
    cmp #(WORLD_H/2+1)
    bcc @ys
    sta v_ay
    lda #WORLD_H
    sec
    sbc v_ay
@up:
    inc v_sg
    inc v_sg
@ys:
    sta v_ay
    ; dist ~ max + 3/8 min
    cmp v_ax
    bcs @ymax
    lsr a
    lsr a
    sta v_dist
    lsr a
    clc
    adc v_dist
    adc v_ax
    sta v_dist
    rts
@ymax:
    lda v_ax
    lsr a
    lsr a
    sta v_dist
    lsr a
    clc
    adc v_dist
    adc v_ay
    sta v_dist
    rts

; Returns A = bearing 0..15 of the last sd_vec. Clobbers X, Y.
sd_vec_ang:
    lda v_ax
    cmp v_ay
    bcs @wide
    sta tmp0                ; min
    lda v_ay
    jsr @lvl
    tya
    jmp @sgn
@wide:
    lda v_ay
    sta tmp0
    lda v_ax
    jsr @lvl
    sty tmp0
    lda #$04
    sec
    sbc tmp0
@sgn:                       ; A = 0..4, up -> sideways
    ldx v_sg
    beq @dr
    dex
    beq @dl
    dex
    beq @x                  ; up-right
    eor #$0F                ; up-left: 16 - q
    clc
    adc #$01
    and #15
@x: rts
@dr:                        ; down-right: 8 - q
    eor #$FF
    clc
    adc #$09
    rts
@dl:                        ; down-left: 8 + q
    clc
    adc #$08
    rts
; A = max, tmp0 = min -> Y = 0 (<11 deg), 1 (<34 deg), 2
@lvl:
    ldy #$00
    lsr a
    sta tmp1                ; max/2
    lsr a
    sta tmp2                ; max/4
    lsr a
    sta tmp3                ; max/8
    lsr a
    eor #$FF
    sec
    adc tmp2                ; max/4 - max/16
    cmp tmp0
    bcs @lx
    iny
    lda tmp1
    clc
    adc tmp3
    cmp tmp0
    bcs @lx
    iny
@lx:
    rts

; =====================================================================
; DAMAGE
; =====================================================================
; A = damage to Kael
sd_hurt_player:
    ldx sd_over
    bne @x
    ldx sh_shield+0
    beq @raw
    asl a                   ; shield soaks it at 4 battery per point
    asl a
    jsr sd_drain
    lda #SFX_SHIELD
    jmp sd_sfx
@raw:
    ldx sh_inv+0
    bne @x
    ldx boss_state
    cpx #ST_FIGHT
    bne @x
    sta s_dmg
    lda #50
    sta sh_inv+0
    lda #10
    sta sd_shake
    lda sh_x+0
    sta s_x
    lda sh_y+0
    sta s_y
    lda #$01
    jsr sd_fx
    lda #SFX_EXPLODE
    jsr sd_sfx
    lda hud_dirty
    ora #HUD_PHP
    sta hud_dirty
    lda pl_hp
    sec
    sbc s_dmg
    beq @dead
    bcs @live
@dead:
    lda #$00
    sta pl_hp
    ldx #$00
    jmp sd_ko
@live:
    sta pl_hp
@x: rts

; A = damage to Zorath
sd_hurt_enemy:
    sta s_dmg
    lda boss_state
    cmp #ST_FIGHT
    bne @x
    lda #$05
    sta boss_hit_fl
    lda e_acc
    clc
    adc s_dmg
    sta e_acc
    lda hud_dirty
    ora #HUD_EHP
    sta hud_dirty
    lda #SFX_DASH
    jsr sd_sfx
    lda boss_hp
    sec
    sbc s_dmg
    beq @dead
    bcs @live
@dead:
    lda #$00
    sta boss_hp
    ldx #$01
    jmp sd_ko
@live:
    ; Announce the rage threshold once, as it is crossed
    cmp #SD_RAGE_HP
    bcs @set
    ldx boss_hp
    cpx #SD_RAGE_HP
    bcc @set
    pha
    lda #MSG_RAGE
    jsr sd_say
    lda #30
    sta e_nova
    lda #SFX_ALARM
    jsr sd_sfx
    pla
@set:
    sta boss_hp
@x: rts

; =====================================================================
; BULLETS
; =====================================================================
; Spawn s_t at (s_x, s_y) heading s_a. Silently fails when slots are full.
sd_spawn:
    ldx #$00
    ldy #NPB
    lda s_t
    cmp #BT_GATLING
    bcc @f
    ldx #NPB
    ldy #NB
@f:
    sty s_i
@lp:
    lda bu_t,x
    beq @ok
    inx
    cpx s_i
    bne @lp
    rts
@ok:
    ldy s_t
    tya
    sta bu_t,x
    lda sd_bt_life,y
    sta bu_life,x
    lda s_x
    sta bu_x,x
    lda s_y
    jsr sd_wrap_y
    sta bu_y,x
    lda s_a
    sta bu_ang,x
    ; fall through

; Bullet X velocity from its type and angle
sd_bullet_vel:
    ldy bu_t,x
    lda sd_bt_spd,y
    sta tmp0
    ora bu_ang,x
    tay
    lda sd_spd_lo,y
    sta bu_vxl,x
    lda sd_spd_hi,y
    sta bu_vxh,x
    ldy bu_ang,x
    lda sd_cos,y
    ora tmp0
    tay
    lda sd_spd_lo,y
    sta bu_vyl,x
    lda sd_spd_hi,y
    sta bu_vyh,x
    rts

sd_bullets:
    ldx #NB-1
@lp:
    lda bu_t,x
    beq @next
    stx s_sx
    jsr sd_bullet_step
    ldx s_sx
    lda boss_state          ; a KO wipes every bullet mid-loop
    cmp #ST_FIGHT
    bne @x
@next:
    dex
    bpl @lp
@x: rts

sd_bullet_step:
    dec bu_life,x
    bne @mv
    jmp sd_bullet_pop
@mv:
    lda bu_xl,x
    clc
    adc bu_vxl,x
    sta bu_xl,x
    lda bu_x,x
    adc bu_vxh,x
    sta bu_x,x
    sta v_x0
    sta s_x
    lda bu_yl,x
    clc
    adc bu_vyl,x
    sta bu_yl,x
    lda bu_y,x
    adc bu_vyh,x
    jsr sd_wrap_y
    sta bu_y,x
    sta v_y0
    sta s_y

    ; --- Guidance or gravity, staggered by slot
    lda bu_t,x
    cmp #BT_SEEKER
    beq @seek
    cmp #BT_MISSILE
    beq @home
    txa
    clc
    adc frame_lo
    and #$03
    bne @planet
    jsr sd_bullet_gravity
    jmp @planet
@seek:
    txa
    clc
    adc frame_lo
    and #$03
    bne @planet
    ldy #$01
    bne @steer
@home:
    txa
    clc
    adc frame_lo
    and #$07
    bne @planet
    ldy #$00
@steer:
    lda sh_x,y
    sta v_x1
    lda sh_y,y
    sta v_y1
    jsr sd_vec
    jsr sd_vec_ang
    ldx s_sx
    sec
    sbc bu_ang,x
    and #15
    beq @planet
    cmp #$08
    lda #$01
    bcc @tn
    lda #$0F
@tn:
    clc
    adc bu_ang,x
    and #15
    sta bu_ang,x
    jsr sd_bullet_vel

    ; --- Planet blocks fire; the hole just eats it
@planet:
    lda v_x0
    sec
    sbc #(PLANET_X-32)
    cmp #64
    bcs @moons
    lda v_y0
    sec
    sbc #(PLANET_Y-32)
    cmp #64
    bcs @moons
    lda #PLANET_X
    sta v_x1
    lda #PLANET_Y
    sta v_y1
    jsr sd_vec
    ldy boss_phase
    lda v_dist
    cmp sd_bul_rp,y
    bcs @moons
    jmp sd_bullet_pop
@moons:
    ldy mo_n
@ml:
    dey
    bmi @who
    lda v_x0
    sec
    sbc mo_x,y
    clc
    adc #$09
    cmp #$12
    bcs @ml
    lda v_y0
    sec
    sbc mo_y,y
    clc
    adc #$09
    cmp #$12
    bcs @ml
    jmp sd_bullet_pop

@who:
    lda bu_t,x
    cmp #BT_GATLING
    bcc @vs_zorath
    ; --- Enemy fire vs Kael
    tay
    lda sd_bt_rad,y
    ldy #$00
    jsr sd_touch
    bcs @x
    lda sd_over
    bne @parry
    lda sh_shield+0
    beq @hurt
    lda sd_parry
    beq @hurt
@parry:                     ; reflect it as a seeker!
    lda #BT_SEEKER
    sta bu_t,x
    lda #90
    sta bu_life,x
    lda sh_ang+0
    sta bu_ang,x
    jsr sd_bullet_vel
    lda #MSG_PARRY
    jsr sd_say
    lda #SFX_LANCE
    jmp sd_sfx
@hurt:
    ldy bu_t,x
    lda sd_bt_dmg,y
    pha
    jsr sd_bullet_pop
    pla
    jmp sd_hurt_player
@x: rts

    ; --- Kael's fire vs missiles, then vs the dreadnought
@vs_zorath:
    ldy #NB-1
@ms:
    lda bu_t,y
    cmp #BT_MISSILE
    bne @mn
    lda bu_x,y
    sec
    sbc v_x0
    clc
    adc #$07
    cmp #$0E
    bcs @mn
    lda bu_y,y
    sec
    sbc v_y0
    clc
    adc #$07
    cmp #$0E
    bcs @mn
    lda #$00
    sta bu_t,y
    sta bu_t,x
    lda #$01
    jsr sd_fx
    lda #SFX_EXPLODE
    jmp sd_sfx
@mn:
    dey
    cpy #NPB-1
    bne @ms
    lda #16
    ldy #$01
    jsr sd_touch
    bcs @x
    ldy bu_t,x
    lda sh_shield+1
    beq @wound
    cpy #BT_LANCE           ; only the lance pierces the deflector
    beq @wound
    jsr sd_bullet_pop
    lda #SFX_SHIELD
    jmp sd_sfx
@wound:
    lda sd_bt_dmg,y
    pha
    jsr sd_bullet_pop
    pla
    jmp sd_hurt_enemy

; Carry clear if point (v_x0,v_y0) is within A px (box) of ship Y
sd_touch:
    sta s_dmg
    lda v_x0
    sec
    sbc sh_x,y
    bpl @xp
    eor #$FF
    clc
    adc #$01
@xp:
    cmp s_dmg
    bcs @x
    lda v_y0
    sec
    sbc sh_y,y
    bcs @yp
    eor #$FF
    adc #$01
@yp:
    cmp #(WORLD_H/2+1)
    bcc @ys
    sta tmp0
    lda #WORLD_H
    sec
    sbc tmp0
@ys:
    cmp s_dmg
@x: rts

; Destroy bullet X with a spark (missiles explode)
sd_bullet_pop:
    ldy #$00
    lda bu_t,x
    cmp #BT_PLASMA
    bcc @k
    cmp #BT_SHARD
    bcs @k
    iny
@k:
    lda #$00
    sta bu_t,x
    tya
    jmp sd_fx

; Curve bullet X around the well
sd_bullet_gravity:
    lda #PLANET_X
    sta v_x1
    lda #PLANET_Y
    sta v_y1
    jsr sd_vec
    lda v_dist
    cmp #96
    bcs @x
    and #$F0
    sta s_t
    jsr sd_vec_ang
    ldx s_sx
    sta v_ang
    ora s_t
    tay
    lda (sd_gp4),y
    bmi @nx
    clc
    adc bu_vxl,x
    sta bu_vxl,x
    bcc @y
    inc bu_vxh,x
    bcs @y
@nx:
    clc
    adc bu_vxl,x
    sta bu_vxl,x
    bcs @y
    dec bu_vxh,x
@y:
    ldy v_ang
    lda sd_cos,y
    ora s_t
    tay
    lda (sd_gp4),y
    bmi @ny
    clc
    adc bu_vyl,x
    sta bu_vyl,x
    bcc @x
    inc bu_vyh,x
    rts
@ny:
    clc
    adc bu_vyl,x
    sta bu_vyl,x
    bcs @x
    dec bu_vyh,x
@x: ldx s_sx
    rts

; =====================================================================
; WEAPON CAPSULES
; =====================================================================
sd_pickup:
    lda frame_lo
    and #$01
    beq @go
    rts
@go:
    lda pk_type
    bne @live
    dec pk_next
    bne @x
    ; Pop one in, well clear of the planet
    lda #130
    sta pk_next
    lda #240
    sta pk_tmr
    jsr sd_rand
    and #$07
    tay
    lda sd_pk_x,y
    sta pk_x
    sta s_x
    lda sd_pk_y,y
    sta pk_y
    sta s_y
    ; Hurting badly? Kael is owed a repair kit more often than not.
    lda pl_hp
    cmp #$05
    bcs @any
    lda rng_hi
    and #$01
    bne @any
    lda #$04
    bne @set
@any:
    jsr sd_rand
    and #$07
    tay
    lda sd_pk_roll,y
@set:
    sta pk_type
    lda #$01
    jsr sd_fx
    lda #SFX_BLIP
    jmp sd_sfx
@x: rts

@live:
    dec pk_tmr
    bne @drift
    lda #$00
    sta pk_type
    rts
@drift:
    lda frame_lo
    and #$02
    bne @grab
    inc pk_x
@grab:
    lda pk_x
    sta v_x0
    lda pk_y
    sta v_y0
    lda #14
    ldy #$00
    jsr sd_touch
    bcc @kael
    lda #20
    ldy #$01
    jsr sd_touch
    bcs @x
    ; Zorath steals it: armour patch + deflector
    lda #$00
    sta pk_type
    lda #100
    sta sh_shield+1
    lda boss_hp
    clc
    adc #$03
    cmp #B9_MAX_HP
    bcc @eh
    lda #B9_MAX_HP
@eh:
    sta boss_hp
    lda hud_dirty
    ora #HUD_EHP
    sta hud_dirty
    lda #MSG_STOLE
    jsr sd_say
    lda #SFX_SHIELD
    jmp sd_sfx

@kael:
    lda pk_type
    clc
    adc #MSG_CAPS-1
    jsr sd_say
    ldy pk_type
    lda #$00
    sta pk_type
    cpy #$04
    beq @repair
    bcs @aegis
    sty sd_wpn
    lda sd_pk_ammo,y
    sta sd_ammo
    lda #HUD_WPN
    bne @snd
@repair:
    lda pl_hp
    clc
    adc #$05
    cmp sd_max_hp
    bcc @ph
    lda sd_max_hp
@ph:
    sta pl_hp
    lda #HUD_PHP
    bne @snd
@aegis:
    lda #SD_ENERGY
    sta sd_energy
    lda #240
    sta sd_over
    lda #HUD_EN
@snd:
    ora hud_dirty
    sta hud_dirty
    lda #SFX_POWER
    jmp sd_sfx

; =====================================================================
; MOONS, EFFECTS, SOUND
; =====================================================================
sd_moons_move:
    ldy boss_phase
    lda mo_phl
    clc
    adc sd_moon_spd,y
    sta mo_phl
    bcc @nc
    inc mo_ph
@nc:
    ldy mo_ph
    ldx #$00
@lp:
    lda sd_orb_x,y
    sta mo_x,x
    lda sd_orb_y,y
    sta mo_y,x
    tya
    eor #$80
    tay
    inx
    cpx #$02
    bne @lp
    rts

sd_effects:
    ; Explosion timers
    ldx #NFX-1
@fx:
    lda ef_t,x
    beq @fn
    dec ef_t,x
@fn:
    dex
    bpl @fx
    ; Banner timeout
    lda sd_msgt
    beq @shake
    dec sd_msgt
    bne @shake
    lda #MSG_NONE
    sta sd_msg
    lda hud_dirty
    ora #HUD_MSG
    sta hud_dirty
@shake:
    ldy #$00
    lda sd_shake
    beq @ss
    dec sd_shake
    and #$03
    tay
@ss:
    lda sd_shake_x,y
    sta scroll_x
    lda sd_shake_y,y
    sta scroll_y
    ; Backdrop flash (a dim red pulse, not a strobe)
    lda sd_flash
    beq @spin
    dec sd_flash
    ldx #$06
    cmp #$02
    bcs @bg
    ldx #$0F
@bg:
    stx pal_buf+0
    stx pal_buf+16
    lda #$01
    sta pal_dirty
@spin:
    ; The accretion disc spins by rotating its three colours
    lda boss_phase
    cmp #$02
    bne @x
    lda frame_lo
    and #$03
    bne @x
    ldy pal_buf+5
    lda pal_buf+6
    sta pal_buf+5
    lda pal_buf+7
    sta pal_buf+6
    sty pal_buf+7
    lda #$01
    sta pal_dirty
@x: rts

; A = 0 spark / 1 explosion at (s_x, s_y). Preserves X, Y.
sd_fx:
    sta tmp0
    txa
    pha
    ldx #NFX-1
@lp:
    lda ef_t,x
    beq @ok
    dex
    bpl @lp
    ldx tmp0
    beq @x                  ; never bump an explosion for a spark
    lda frame_lo
    and #NFX-1
    tax
@ok:
    lda s_x
    sta ef_x,x
    lda s_y
    sta ef_y,x
    lda tmp0
    sta ef_k,x
    beq @sp
    lda #19
    bne @st
@sp:
    lda #$08
@st:
    sta ef_t,x
@x: pla
    tax
    rts

; Play SFX A unless something more important is sounding. Preserves X, Y.
sd_sfx:
    sta tmp4
    txa
    pha
    ldx sfx_id
    lda sfx_tmr
    beq @ok
    lda sd_sfx_prio,x
    ldx tmp4
    cmp sd_sfx_prio,x
    beq @ok
    bcs @x
@ok:
    lda tmp4
    jsr call_audio_play_sfx
@x: pla
    tax
    rts

sd_rand:
    jsr rng_next
    jsr rng_next
    jsr rng_next
    eor frame_lo
    rts

; Show banner A for ~1 second. Preserves X, Y.
sd_say:
    sta sd_msg
    lda #56
    sta sd_msgt
    lda hud_dirty
    ora #HUD_MSG
    sta hud_dirty
    rts

; =====================================================================
; HUD: at most one VRAM packet per frame, most urgent first
; =====================================================================
sd_hud:
    lda vram_len
    bne @x
    lda hud_dirty
    beq @x
    ldx #$00
@find:
    lsr a
    bcs @got
    inx
    bne @find
@got:
    lda hud_dirty
    eor sd_bit,x
    sta hud_dirty
    lda sd_hud_lo,x
    sta ptr2
    lda sd_hud_hi,x
    sta ptr2+1
    jmp (ptr2)
@x: rts

; Open a packet: A = PPU hi, Y = PPU lo, X = length. Returns X = write index.
sd_pkt:
    sta vram_buf+0
    sty vram_buf+1
    stx vram_buf+2
    ldx #$03
    rts
sd_pkt_end:
    lda #$00
    sta vram_buf,x
    stx vram_len
    rts

; tmp0 = quarter-cells filled, tmp1 = tile base, tmp2 = cells
sd_bar:
    lda tmp0
    cmp #$04
    bcc @part
    sbc #$04
    sta tmp0
    lda #$04
    bne @put
@part:
    ldy #$00
    sty tmp0
@put:
    clc
    adc tmp1
    sta vram_buf,x
    inx
    dec tmp2
    bne sd_bar
    jmp sd_pkt_end

sd_h_php:                   ; 2 HP per cell
    lda pl_hp
    asl a
    sta tmp0
    lda #TB_HP
    sta tmp1
    lda sd_max_hp
    lsr a
    sta tmp2
    tax
    lda #$20
    ldy #$41
    jsr sd_pkt
    jmp sd_bar
sd_h_ehp:                   ; 4 HP per cell
    lda boss_hp
    sta tmp0
    lda #TB_HP
    sta tmp1
    lda #12
    sta tmp2
    tax
    lda #$20
    ldy #$53
    jsr sd_pkt
    jmp sd_bar
sd_h_en:
    lda sd_energy
    lsr a
    sta tmp0
    lda #TB_EN
    sta tmp1
    lda #$08
    sta tmp2
    tax
    lda #$20
    ldy #$61
    jsr sd_pkt
    jmp sd_bar

sd_h_wpn:                   ; "SPREAD 24"
    lda #$20
    ldy #$74
    ldx #10
    jsr sd_pkt
    lda sd_wpn
    asl a
    asl a
    asl a
    tay
@nm:
    lda sd_wpn_names,y
    sta vram_buf,x
    inx
    iny
    cpx #11
    bne @nm
    lda #$20
    sta vram_buf+11
    sta vram_buf+12
    ldy sd_wpn
    beq @e
    ldy #'0'
    lda sd_ammo
@d:
    cmp #10
    bcc @u
    sbc #10
    iny
    bne @d
@u:
    sty vram_buf+11
    ora #'0'
    sta vram_buf+12
@e:
    ldx #13
    jmp sd_pkt_end

sd_h_top:                   ; win pips either side of ROUND n
    lda #$20
    ldy #$26
    ldx #19
    jsr sd_pkt
    ldy #$00
@c:
    lda sd_top_str,y
    sta vram_buf,x
    inx
    iny
    cpy #19
    bne @c
    lda boss_phase
    clc
    adc #'1'
    sta vram_buf+15
    ldy #TB_PIP+1
    lda sd_pwins
    beq @e1
    sty vram_buf+3
    cmp #$02
    bcc @e1
    sty vram_buf+4
@e1:
    lda sd_ewins
    beq @e2
    sty vram_buf+19
    cmp #$02
    bcc @e2
    sty vram_buf+18
@e2:
    jmp sd_pkt_end

sd_h_msg:
    ldy sd_msg
    lda sd_msg_lo,y
    sta ptr0
    lda sd_msg_hi,y
    sta ptr0+1
    lda #$21
    ldy #$28
    ldx #16
    bne sd_text
sd_h_hint:
    lda #<sd_hint_a
    ldy #>sd_hint_a
    ldx #$02
    bne sd_hint_row
sd_h_hnt2:
    lda #<sd_hint_b
    ldy #>sd_hint_b
    ldx #$22
sd_hint_row:
    sta ptr0
    sty ptr0+1
    stx tmp0
    lda sd_hint
    beq @t
    lda #<sd_blank
    sta ptr0
    lda #>sd_blank
    sta ptr0+1
@t:
    lda #$23
    ldy tmp0
    ldx #28
; Copy X chars from (ptr0) into a packet at A:Y
sd_text:
    jsr sd_pkt
    ldy #$00
@c:
    lda (ptr0),y
    sta vram_buf,x
    inx
    iny
    cpy vram_buf+2
    bne @c
    jmp sd_pkt_end

; =====================================================================
; RENDERING
; OAM slots 0..3 are Kael's and never flicker. Everything else walks the
; other 60 slots with stride 7 from a start that moves every frame, so an
; overloaded scanline shimmers instead of losing the same sprites.
; =====================================================================
sd_draw:
    lda #60
    sta sd_oamn
    lda sd_oamst
    cmp #196
    bcc @sa
    sbc #196
    jmp @sb
@sa:
    adc #44
@sb:
    sta sd_oamst
    clc
    adc #16
    sta sd_oam

    ; --- Kael
    lda sd_hide
    cmp #$01
    bne @kael
    jmp @kdone
@kael:
    lda sh_inv+0
    and #$04
    bne @kaux
    ldy sh_ang+0
    lda sd_or_flip,y
    sta s_flip
    ldx #$00
    asl a
    bcc @fy
    ldx #$02
@fy:
    asl a
    bcc @fx
    inx
@fx:
    stx tmp4                ; tile order XOR mask
    lda sd_or_frame,y
    asl a
    asl a
    clc
    adc #T_PLAYER
    sta tmp3
    ldx #$03
@kp:
    txa
    asl a
    asl a
    tay
    lda sh_y+0
    clc
    adc sd_p_oy,x
    jsr sd_wrap_y
    sta oam_buf,y
    txa
    eor tmp4
    clc
    adc tmp3
    sta oam_buf+1,y
    lda s_flip
    sta oam_buf+2,y
    lda sh_x+0
    clc
    adc sd_p_ox,x
    sta oam_buf+3,y
    dex
    bpl @kp
@kaux:
    lda sh_thr+0
    beq @kshield
    ldx #$00
    lda #<sd_tail_s
    ldy #>sd_tail_s
    jsr sd_flame_tbl
    lda sh_ang+0
    eor #$08
    jsr sd_flame
@kshield:
    lda sh_shield+0
    ora sd_over
    beq @kdone
    ; Overshield blinks out over its last second
    lda sd_over
    beq @kr
    cmp #50
    bcs @kr
    and #$04
    beq @kdone
@kr:
    lda #$03
    ldy sd_over
    bne @kc
    ldy sd_parry
    bne @kc
    lda #$00
@kc:
    sta tmp3
    ldx #$00
    lda #<sd_ring_s
    ldy #>sd_ring_s
    jsr sd_ring
@kdone:

    ; --- Zorath
    lda sd_hide
    cmp #$02
    bne @zorath
    jmp @edone
@zorath:
    ldy sh_ang+1
    lda sd_or_flip,y
    sta s_flip
    ldx #$00
    asl a
    bcc @ey
    ldx #$0C
@ey:
    asl a
    bcc @ex
    inx
    inx
    inx
@ex:
    stx s_j
    lda sd_or_frame,y
    asl a
    asl a
    asl a
    asl a
    clc
    adc #T_ENEMY
    sta s_i
    lda #$01
    ldy boss_hit_fl
    beq @ep
    lda #$02
@ep:
    ora s_flip
    sta tmp3
    ldx #15
@el:
    lda sh_x+1
    clc
    adc sd_e_ox,x
    sta tmp0
    lda sh_y+1
    clc
    adc sd_e_oy,x
    sta tmp1
    txa
    eor s_j
    clc
    adc s_i
    sta tmp2
    jsr sd_spr
    dex
    bpl @el

    lda sh_thr+1
    beq @echg
    ldx #$01
    lda #<sd_tail_l
    ldy #>sd_tail_l
    jsr sd_flame_tbl
    lda sh_ang+1
    clc
    adc #$07
    jsr sd_flame
    lda sh_ang+1
    clc
    adc #$09
    jsr sd_flame
    lda sh_thr+1
    lsr a
    beq @echg
    lda #<sd_ring_l         ; ramming burn: extra plume
    ldy #>sd_ring_l
    jsr sd_flame_tbl
    lda sh_ang+1
    eor #$08
    jsr sd_flame
@echg:
    lda e_chg
    beq @eshield
    ; Cannon charge: a plasma ball swelling at the nose
    ldy sh_ang+1
    lda sh_x+1
    clc
    adc sd_nose,y
    sta s_x
    lda sd_cos,y
    tay
    lda sh_y+1
    clc
    adc sd_nose,y
    jsr sd_wrap_y
    sta s_y
    lda e_chg
    cmp #14
    bcc @big
    lda #T_ORB
    sta tmp2
    lda #$03
    sta tmp3
    jsr sd_spr_c
    jmp @eshield
@big:
    lda frame_lo
    lsr a
    and #$01
    clc
    adc #T_PLASMA0
    sta tmp2
    lda #$03
    jsr sd_quad
@eshield:
    lda sh_shield+1
    beq @edone
    cmp #24
    bcs @er
    and #$04
    beq @edone
@er:
    lda #$00
    sta tmp3
    ldx #$01
    lda #<sd_ring_l
    ldy #>sd_ring_l
    jsr sd_ring
@edone:

    ; --- Capsule
    lda pk_type
    beq @bul
    lda pk_tmr
    cmp #50
    bcs @cap
    and #$04
    beq @bul
@cap:
    ldy pk_type
    lda sd_cap_tile-1,y
    sta tmp2
    lda sd_cap_attr-1,y
    sta tmp3
    lda pk_x
    ldy pk_y
    jsr sd_spr16

    ; --- Bullets
@bul:
    ldx #NB-1
@bl:
    ldy bu_t,x
    beq @bn
    lda bu_x,x
    sta s_x
    lda bu_y,x
    sta s_y
    cpy #BT_PLASMA
    beq @plas
    lda sd_bt_tile,y
    sta tmp2
    lda sd_bt_attr,y
    sta tmp3
    lda sd_bt_rot,y
    beq @bs
    ldy bu_ang,x
    lda sd_or_frame,y
    clc
    adc tmp2
    sta tmp2
    lda sd_or_flip,y
    ora tmp3
    sta tmp3
@bs:
    jsr sd_spr_c
    jmp @bn
@plas:
    lda frame_lo
    lsr a
    lsr a
    and #$01
    clc
    adc #T_PLASMA0
    sta tmp2
    lda #$01
    jsr sd_quad
@bn:
    dex
    bpl @bl

    ; --- Effects
    ldx #NFX-1
@fl:
    lda ef_t,x
    beq @fn
    ldy ef_x,x
    sty s_x
    ldy ef_y,x
    sty s_y
    ldy ef_k,x
    bne @boom
    ldy #T_SPARK
    cmp #$04
    bcs @sk
    iny
@sk:
    sty tmp2
    lda #$03
    sta tmp3
    jsr sd_spr_c
    jmp @fn
@boom:
    tay
    lda sd_boom_frame,y
    sta tmp2
    lda #$03
    jsr sd_quad
@fn:
    dex
    bpl @fl

    ; --- Moons last: scenery yields sprites first
    ldx mo_n
@mn:
    dex
    bmi @x
    lda #T_MOON
    sta tmp2
    lda #$02
    sta tmp3
    lda mo_x,x
    ldy mo_y,x
    jsr sd_spr16
    jmp @mn
@x: rts

; One 8x8 sprite centred on (s_x, s_y); tile tmp2, attr tmp3
sd_spr_c:
    lda s_x
    sec
    sbc #$04
    sta tmp0
    lda s_y
    sec
    sbc #$04
    sta tmp1
; One 8x8 sprite, top-left (tmp0, tmp1) on the torus. Preserves X.
sd_spr:
    lda sd_oamn
    beq @x
    dec sd_oamn
    ldy sd_oam
    lda tmp1
    cmp #WORLD_TOP
    bcs @hi
    adc #WORLD_H
    bcc @yy                 ; always: result < 256
@hi:
    cmp #(WORLD_TOP+WORLD_H)
    bcc @yy
    sbc #WORLD_H
@yy:
    sta oam_buf,y
    lda tmp2
    sta oam_buf+1,y
    lda tmp3
    sta oam_buf+2,y
    lda tmp0
    sta oam_buf+3,y
    tya
    cmp #228
    bcc @add
    sbc #212
    bcs @st
@add:
    adc #28
@st:
    sta sd_oam
@x: rts

; 16x16 block of 4 sequential tiles centred on (A, Y). Preserves X.
sd_spr16:
    sec
    sbc #$08
    sta tmp0
    tya
    sec
    sbc #$08
    sta tmp1
    jsr @pair
    lda tmp0
    sec
    sbc #$10
    sta tmp0
    lda tmp1
    clc
    adc #$08
    sta tmp1
@pair:
    jsr @one
@one:
    jsr sd_spr
    inc tmp2
    lda tmp0
    clc
    adc #$08
    sta tmp0
    rts

; 16x16 made of one quarter tile tmp2 mirrored four ways, palette A,
; centred on (s_x, s_y). Preserves X.
sd_quad:
    sta tmp3
    lda s_x
    sec
    sbc #$08
    sta tmp0
    lda s_y
    sec
    sbc #$08
    sta tmp1
    jsr sd_spr
    jsr @flip_h
    jsr sd_spr
    lda tmp1
    clc
    adc #$08
    sta tmp1
    lda tmp3
    ora #$80
    sta tmp3
    jsr sd_spr
    lda tmp0
    sec
    sbc #$08
    sta tmp0
    lda tmp3
    and #$BF
    sta tmp3
    jmp sd_spr
@flip_h:
    lda tmp0
    clc
    adc #$08
    sta tmp0
    lda tmp3
    ora #$40
    sta tmp3
    rts

sd_flame_tbl:
    sta ptr0
    sty ptr0+1
    rts
; Flame at radius (ptr0), angle A from ship X. Preserves X.
sd_flame:
    and #15
    sta s_a
    lda frame_lo
    lsr a
    and #$01
    clc
    adc #T_FLAME
    sta tmp2
    lda #$03
    sta tmp3
; Sprite tmp2/tmp3 at angle s_a, radius table (ptr0), around ship X
sd_orbit_spr:
    ldy s_a
    lda (ptr0),y
    clc
    adc sh_x,x
    sta s_x
    lda sd_cos,y
    tay
    lda (ptr0),y
    clc
    adc sh_y,x
    sta s_y
    jmp sd_spr_c

; Spinning ring of orbs round ship X; radius table A/Y, palette tmp3
sd_ring:
    sta ptr0
    sty ptr0+1
    lda frame_lo
    lsr a
    bcc @e
    eor #$02                ; alternate frames fill the gaps
@e:
    and #15
    sta s_a
    lda frame_lo
    lsr a
    lsr a
    and #$01
    clc
    adc #T_ORB
    sta tmp2
    lda #$04
    cpx #$00
    beq @n
    lda #$08
@n:
    sta s_i
@lp:
    jsr sd_orbit_spr
    lda #$04
    cpx #$00
    beq @st
    lda #$02
@st:
    clc
    adc s_a
    and #15
    sta s_a
    dec s_i
    bne @lp
    rts

; =====================================================================
; DATA
; =====================================================================
sd_nt_lo:    .byte <sd_nt0_rle, <sd_nt1_rle, <sd_nt2_rle
sd_nt_hi:    .byte >sd_nt0_rle, >sd_nt1_rle, >sd_nt2_rle
sd_grav_lo:  .byte <sd_grav, <(sd_grav+96), <(sd_grav+192)
sd_grav_hi:  .byte >sd_grav, >(sd_grav+96), >(sd_grav+192)
sd_grav4_lo: .byte <sd_grav4, <(sd_grav4+96), <(sd_grav4+192)
sd_grav4_hi: .byte >sd_grav4, >(sd_grav4+96), >(sd_grav4+192)

sd_pals:
    .byte $0F,$00,$10,$30,  $0F,$01,$11,$30,  $0F,$21,$2A,$30,  $0F,$21,$24,$30
    .byte $0F,$11,$21,$30,  $0F,$04,$24,$38,  $0F,$00,$10,$30,  $0F,$16,$28,$30
sd_planet_pals:
    .byte $0F,$02,$1A,$31,  $0F,$06,$16,$28,  $0F,$0C,$1C,$2C

; Per round
sd_moons:    .byte 1, 2, 2
sd_moon_spd: .byte 80, 110, 170
sd_e_turn:   .byte 7, 6, 5
sd_e_gat:    .byte 105, 80, 62
sd_e_plas:   .byte 210, 165, 135
sd_e_msl:    .byte 190, 150, 120
sd_e_dashcd: .byte 200, 160, 120
sd_e_acc:    .byte 9, 8, 7
sd_e_shld:   .byte 70, 80, 90
sd_e_veer:   .byte 66, 66, 76      ; Zorath starts steering round the planet / hole
sd_e_deep:   .byte 42, 42, 52      ; ...and burns straight out of it
sd_bul_rp:   .byte 21, 21, 12

; Per ship: touching planet / hole / moon
sd_ship_rp:  .byte 26, 33
sd_ship_rh:  .byte 14, 20
sd_ship_rm:  .byte 13, 21
sd_moon_dmg: .byte 1, 0

; Per bullet type:      -  PULSE       SPREAD      LANCE       SEEKER
;                          GATLING     PLASMA      MISSILE     SHARD
sd_bt_spd:   .byte 0, SPD_PULSE, SPD_SPREAD, SPD_LANCE, SPD_SEEKER
             .byte SPD_GATLING, SPD_PLASMA, SPD_MISSILE, SPD_SHARD
sd_bt_life:  .byte 0, 46, 34, 44, 100,  76, 70, 150, 80
sd_bt_dmg:   .byte 0, 1, 1, 3, 2,  1, 3, 2, 1
sd_bt_rad:   .byte 0, 0, 0, 0, 0,  7, 11, 8, 7
sd_bt_tile:  .byte 0, T_BOLT, T_BOLT, T_LANCE, T_MISSILE,  T_SHOT, 0, T_MISSILE, T_SHARD
sd_bt_attr:  .byte 0, 0, 0, 3, 0,  1, 1, 1, 3
sd_bt_rot:   .byte 0, 1, 1, 1, 1,  0, 0, 1, 0

; Per weapon: pulse, spread, lance, seeker
sd_wpn_type: .byte BT_PULSE, BT_SPREAD, BT_LANCE, BT_SEEKER
sd_wpn_cd:   .byte 9, 13, 20, 18
sd_wpn_sfx:  .byte SFX_SHOT, SFX_SHOT, SFX_LANCE, SFX_DASH
sd_wpn_names:
    .byte "PULSE   SPREAD  LANCE   SEEKER  "

; Per capsule: 1 spread, 2 lance, 3 seeker, 4 repair, 5 aegis
sd_pk_ammo:  .byte 0, 24, 10, 12
sd_pk_roll:  .byte 1, 2, 3, 4, 5, 1, 2, 3
sd_cap_tile: .byte T_CAPSULE, T_CAPSULE+4, T_CAPSULE+8, T_CAPSULE+12, T_CAPSULE+16
sd_cap_attr: .byte 3, 3, 3, 0, 0
sd_pk_x:     .byte 60, 196, 60, 196, 128, 128, 30, 226
sd_pk_y:     .byte 70, 70, 204, 204, 62, 212, 120, 152

sd_warp_x:   .byte 24, 232, 24, 232
sd_warp_y:   .byte 60, 60, 212, 212
sd_jitter:   .byte 0, 0, 1, 15
sd_spread_off: .byte 1, 15
sd_shake_x:  .byte 0, 2, 0, 1
sd_shake_y:  .byte 0, 1, 2, 0
sd_bit:      .byte $01, $02, $04, $08, $10, $20, $40, $80

; Orientation: 5 drawn frames + flips cover all 16 headings
sd_cos:      .byte 12, 13, 14, 15, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
sd_or_frame: .byte 0, 1, 2, 3, 4, 3, 2, 1, 0, 1, 2, 3, 4, 3, 2, 1
sd_or_flip:  .byte $00, $00, $00, $00, $00, $80, $80, $80
             .byte $80, $C0, $C0, $C0, $40, $40, $40, $40
sd_p_ox:     .byte <-8, 0, <-8, 0
sd_p_oy:     .byte <-8, <-8, 0, 0
sd_e_ox:     .byte <-16, <-8, 0, 8, <-16, <-8, 0, 8, <-16, <-8, 0, 8, <-16, <-8, 0, 8
sd_e_oy:     .byte <-16, <-16, <-16, <-16, <-8, <-8, <-8, <-8, 0, 0, 0, 0, 8, 8, 8, 8
sd_boom_frame:              ; indexed by time left 0..18
    .byte T_BOOM+3, T_BOOM+3, T_BOOM+3, T_BOOM+3, T_BOOM+3
    .byte T_BOOM+2, T_BOOM+2, T_BOOM+2, T_BOOM+2, T_BOOM+2
    .byte T_BOOM+1, T_BOOM+1, T_BOOM+1, T_BOOM+1, T_BOOM+1, T_BOOM+1
    .byte T_BOOM, T_BOOM, T_BOOM

;                  -  BLIP MOVE SEL SHOT DASH EXPL COMP EJCT LANC SHLD POWR ALRM
sd_sfx_prio: .byte 0, 1,   1,   1,  1,   2,   5,   3,   1,   3,   3,   5,   4

sd_hud_lo: .byte <sd_h_php, <sd_h_ehp, <sd_h_wpn, <sd_h_top, <sd_h_msg, <sd_h_hint, <sd_h_hnt2, <sd_h_en
sd_hud_hi: .byte >sd_h_php, >sd_h_ehp, >sd_h_wpn, >sd_h_top, >sd_h_msg, >sd_h_hint, >sd_h_hnt2, >sd_h_en

sd_top_str: .byte TB_PIP, TB_PIP, "    ROUND 1  ", TB_PIP, TB_PIP, "  "

sd_round_msg: .byte MSG_R1, MSG_R2, MSG_R3
MSG_NONE  = 0
MSG_FIGHT = 1
MSG_R1    = 2
MSG_R2    = 3
MSG_R3    = 4
MSG_EDOWN = 5
MSG_WIN   = 6
MSG_PDOWN = 7
MSG_LOSE  = 8
MSG_RAGE  = 9
MSG_PARRY = 10
MSG_STOLE = 11
MSG_CAPS  = 12              ; + capsule type - 1
.define SD_MSGS sd_blank, sd_m1, sd_m2, sd_m3, sd_m4, sd_m5, sd_m6, sd_m7, sd_m8, sd_m9, sd_m10, sd_m11, sd_m12, sd_m13, sd_m14, sd_m15, sd_m16
sd_msg_lo: .lobytes SD_MSGS
sd_msg_hi: .hibytes SD_MSGS
sd_blank:  .byte "                            "
;                 0123456789012345
sd_m1:     .byte "     FIGHT!     "
sd_m2:     .byte "    VESPERA     "
sd_m3:     .byte " VESPERA BURNS! "
sd_m4:     .byte "  THE NULL RIFT "
sd_m5:     .byte " ZORATH REELS!  "
sd_m6:     .byte "ZORATH IS UNMADE"
sd_m7:     .byte "  ROUND LOST... "
sd_m8:     .byte " SHIP DESTROYED "
sd_m9:     .byte "I UNMAKE WORLDS!"
sd_m10:    .byte "     PARRY!     "
sd_m11:    .byte "ZORATH TOOK IT! "
sd_m12:    .byte "  SPREAD SHOT!  "
sd_m13:    .byte "   ION LANCE!   "
sd_m14:    .byte " SEEKER SWARM!  "
sd_m15:    .byte "  HULL REPAIR!  "
sd_m16:    .byte "  OVERSHIELD!   "
;                 0123456789012345678901234567
sd_hint_a: .byte "TURN:< >  UP:THRUST  DN:FLIP"
sd_hint_b: .byte "B:FIRE    A:SHIELD AND PARRY"
