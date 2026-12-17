; =====================================================================
; COLOSSUS ZERO — Side-Scrolling Colossus Platformer & Boss 1: FERRO-MAW
; BANK08 @ $8000 | Assets in BANK18 @ $A000
; 512px 2-Nametable Scrolling Quarry Arena + Sprite-0 Top HUD Split
; Mega Man Physics + Focus Beam + Hanging Crane Crates + 3-Phase Wyrm!
; =====================================================================

.segment "BANK08"

BOSS1_MAX_HP = 64
; Phase thresholds (64 total HP -> 8 HUD pips, 8 HP per pip):
;   Phase 0 (PH:1): 64..45 HP -> Destroy glowing Tail Segments (#3 & #4)! Head armored!
;   Phase 1 (PH:2): 44..21 HP -> Drop Overhead Crane Crates + blast Dorsal Heat-Vent (#1)!
;   Phase 2 (PH:3): 20..1  HP -> Body destroyed! Shoot the enraged, unarmored 32x32 Head!

; ---------------------------------------------------------------------
; PLATFORMER / BOSS 1 INIT
; ---------------------------------------------------------------------
plat_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr clear_nametable_1

    lda #BANK_PLAT_ART
    jsr bank_select_A000

    ; 1. Map Quarry BG Tiles + Platformer/Boss 1 Sprites from MMC5 CHR-ROM Quarter 3!
    jsr mmc5_set_2d_boss1_chr

    ; 2. Upload 512px Quarry Arena: Left NT ($2080) & Right NT ($2480)
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$80
    sta PPUADDR
    lda #<quarry_nt_l_rle
    sta ptr0
    lda #>quarry_nt_l_rle
    sta ptr0+1
    jsr rle_to_ppu

    lda PPUSTATUS
    lda #$24
    sta PPUADDR
    lda #$80
    sta PPUADDR
    lda #<quarry_nt_r_rle
    sta ptr0
    lda #>quarry_nt_r_rle
    sta ptr0+1
    jsr rle_to_ppu

    ; Attributes Left ($23C0) & Right ($27C0)
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    ldy #$00
@al: lda quarry_attr_l,y
    sta PPUDATA
    iny
    cpy #64
    bne @al

    lda PPUSTATUS
    lda #$27
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    ldy #$00
@ar: lda quarry_attr_r,y
    sta PPUDATA
    iny
    cpy #64
    bne @ar

    ; 3. Draw Stationary Top HUD on NT 0 (rows 1..3) + Divider on NT 1 row 3
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$21
    sta PPUADDR
    lda #<str_phud_r1
    sta ptr0
    lda #>str_phud_r1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #<str_phud_r2
    sta ptr0
    lda #>str_phud_r2
    sta ptr0+1
    jsr ppu_write_str

    ; Row 3 Solid Divider on BOTH NT 0 ($2060) and NT 1 ($2460) for seamless HUD split!
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$60
    sta PPUADDR
    lda #$02
    ldx #32
@d0: sta PPUDATA
    dex
    bne @d0

    lda PPUSTATUS
    lda #$24
    sta PPUADDR
    lda #$60
    sta PPUADDR
    lda #$02
    ldx #32
@d1: sta PPUDATA
    dex
    bne @d1

    ; 4. Load Quarry & Boss Palettes
    ldy #$00
@pp: lda plat_palettes,y
    sta pal_buf,y
    iny
    cpy #32
    bne @pp

    ; 5. Initialize Player Kael on left catwalk (world x=56, y=176)
    lda #56
    sta pl_x_lo
    lda #$00
    sta pl_x_hi
    sta pl_vy_lo
    sta pl_vy_hi
    sta pl_dir
    sta pl_ladder
    sta pl_charge
    sta pl_invuln
    sta pl_shoot_cd
    sta pl_anim
    sta cam_x
    sta scroll_x
    sta scroll_y
    lda #176
    sta pl_y
    lda #$01
    sta pl_ground
    sta hud_dirty
    lda max_pilot_hp
    bne @hp_ok
    lda #$06
@hp_ok:
    sta pl_hp

    ; 6. Initialize COLOSSUS BOSS 1: FERRO-MAW on far right (world x=400, y=128)
    lda #BOSS1_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state      ; 0 = armored sweep
    sta boss_dir        ; 0 = surging Left
    sta boss_hit_fl
    sta fm_hist_idx
    lda #130
    sta boss_tmr
    lda #<400
    sta fm_hx_lo
    lda #>400
    sta fm_hx_hi
    lda #116
    sta fm_hy
    sta fm_ty

    ; Pre-fill 32-entry trail ring buffer tightly connected (2px per entry!) behind head!
    ldx #$00
    lda #<400
    sta tmp0
    lda #>400
    sta tmp1
@init_h:
    lda tmp0
    sta fm_hist_xlo,x
    lda tmp1
    sta fm_hist_xhi,x
    lda #124
    sta fm_hist_y,x
    lda tmp0
    clc
    adc #$02
    sta tmp0
    bcc @ih_ok
    inc tmp1
@ih_ok:
    inx
    cpx #32
    bne @init_h

    ; 7. Initialize 2 Overhead Hanging Crane Crates at world x=112 and x=384!
    lda #$00
    sta cr_state+0
    sta cr_state+1
    sta cr_x_hi+0
    lda #112
    sta cr_x_lo+0
    lda #>384
    sta cr_x_hi+1
    lda #<384
    sta cr_x_lo+1
    lda #64
    sta cr_y+0
    sta cr_y+1
    lda #$00
    sta cr_tmr+0
    sta cr_tmr+1

    ; Clear bullets & hazards
    ldx #(MAX_PBUL - 1)
    lda #$00
@cb: sta pb_act,x
    dex
    bpl @cb
    ldx #(MAX_HAZ - 1)
@ch: sta haz_act,x
    dex
    bpl @ch

    ; Ensure Hard Rock Boss Theme is pumping!
    lda aud_song
    cmp #SONG_HARDROCK
    beq @snd_ok
    lda #SONG_HARDROCK
    jsr call_audio_play_song
@snd_ok:
    ; Enable Sprite-0 HUD split!
    lda #$01
    sta hud_split_en
    jmp ppu_on

plat_palettes:
    ; BG Palettes
    .byte $0F,$00,$10,$30   ; BG0: Cavern backdrop & crisp HUD white
    .byte $0F,$07,$17,$27   ; BG1: Riveted Rust-Steel Quarry Walls
    .byte $0F,$0C,$2C,$37   ; BG2: Cyan-Steel Scaffolding Girders & Ladders
    .byte $0F,$06,$16,$27   ; BG3: Glowing Molten Slag Pit
    ; Sprite Palettes
    .byte $0F,$01,$21,$30   ; SPR0: Pilot Kael (Blue-Steel Ranger)
    .byte $0F,$06,$17,$27   ; SPR1: FERRO-MAW Armored Drill & Body (Bronze/Iron/Gold)
    .byte $0F,$06,$16,$30   ; SPR2: Crimson Saw-Drones / Hit-Flash / Warning Arrows
    .byte $0F,$0C,$27,$30   ; SPR3: Exposed Glowing Heat-Vent & Cyan Focus Beam!

str_phud_r1: .byte "KAEL:       FERRO-MAW:        ", 0
str_phud_r2: .byte "PH:1 SHOOT GLOWING TAIL PARTS ", 0

ph_hint_lo:  .byte <str_ph1_h, <str_ph2_h, <str_ph3_h
ph_hint_hi:  .byte >str_ph1_h, >str_ph2_h, >str_ph3_h
str_ph1_h:   .byte "1 SHOOT GLOWING TAIL PARTS "
str_ph2_h:   .byte "2 DROP CRATES / HIT VENT!  "
str_ph3_h:   .byte "3 ARMOR GONE! HIT THE HEAD!"

; ---------------------------------------------------------------------
; PLATFORMER FRAME TICK
; ---------------------------------------------------------------------
plat_tick:
    lda #BANK_PLAT_ART
    jsr bank_select_A000

    ; Update Player, Bullets, Crane Crates, Ferro-Maw AI, Hazards
    jsr plat_update_player
    jsr plat_update_camera
    jsr plat_update_bullets
    jsr plat_update_crates
    jsr plat_update_ferromaw
    jsr plat_update_hazards

    ; Check if Victory or Defeat transitioned game_state!
    lda game_state
    cmp #STATE_BOSS_VICTORY
    bne @chk_defeat
    lda #$00
    sta hud_split_en
    jmp call_cinema_init_boss_victory
@chk_defeat:
    cmp #STATE_OVERWORLD
    bne @still_fighting
    jmp boss_finish_defeat

@still_fighting:
    jsr plat_update_hud
    jmp plat_draw_all

; ---------------------------------------------------------------------
; UPDATE PLAYER KAEL (Run, Jump, Ladders, Slag Bounce, Pulse/Focus Shot)
; ---------------------------------------------------------------------
plat_update_player:
    lda pl_shoot_cd
    beq @ncd
    dec pl_shoot_cd
@ncd:
    lda pl_invuln
    beq @ninv
    dec pl_invuln
@ninv:

    ; --- Horizontal Movement (2px/frame) ---
    lda pad1
    and #BTN_LEFT
    beq @chk_right
    lda #$01
    sta pl_dir
    inc pl_anim
    ; Try moving left 2px (check wall at x-2, y+4 and y+14)
    lda pl_x_lo
    sec
    sbc #$02
    sta tmp0
    lda pl_x_hi
    sbc #$00
    sta tmp1
    ; Clamp left wall >= 18
    bne @ml_chk
    lda tmp0
    cmp #18
    bcc @chk_ladder
@ml_chk:
    lda pl_y
    clc
    adc #$08
    sta tmp2
    jsr plat_col_at
    cmp #$01
    beq @chk_ladder
    lda tmp0
    sta pl_x_lo
    lda tmp1
    sta pl_x_hi
    jmp @chk_ladder

@chk_right:
    lda pad1
    and #BTN_RIGHT
    beq @chk_ladder
    lda #$00
    sta pl_dir
    inc pl_anim
    lda pl_x_lo
    clc
    adc #$02
    sta tmp0
    lda pl_x_hi
    adc #$00
    sta tmp1
    ; Clamp right wall <= 478 ($01DE)
    lda tmp1
    beq @mr_chk
    lda tmp0
    cmp #$DE
    bcs @chk_ladder
@mr_chk:
    ; Check right edge x+14
    lda tmp0
    clc
    adc #14
    sta tmp0
    lda tmp1
    adc #$00
    sta tmp1
    lda pl_y
    clc
    adc #$08
    sta tmp2
    jsr plat_col_at
    cmp #$01
    beq @chk_ladder
    lda pl_x_lo
    clc
    adc #$02
    sta pl_x_lo
    bcc @chk_ladder
    inc pl_x_hi

    ; --- Ladder Check (seamless climbing UP onto platform tops & DOWN from tops!) ---
@chk_ladder:
    lda pl_x_lo
    clc
    adc #$08
    sta tmp0
    lda pl_x_hi
    adc #$00
    sta tmp1
    ; Check body/feet at pl_y + 12 first
    lda pl_y
    clc
    adc #12
    sta tmp2
    jsr plat_col_at
    cmp #$03            ; Overlapping a ladder?
    beq @can_lad
    ; Also check 1px below feet (pl_y + 17) so pressing DOWN steps onto ladder from top!
    lda pad1
    and #BTN_DOWN
    beq @no_lad_t
    lda pl_y
    clc
    adc #17
    sta tmp2
    jsr plat_col_at
    cmp #$03
    beq @step_dn_lad
@no_lad_t:
    jmp @not_on_lad
@step_dn_lad:
    ; Step down onto ladder below feet!
    lda #$01
    sta pl_ladder
    lda #$00
    sta pl_vy_lo
    sta pl_vy_hi
    inc pl_y
    inc pl_y
    jmp @lad_stay

@can_lad:
    lda pad1
    and #(BTN_UP | BTN_DOWN)
    beq @lad_stay
    lda #$01
    sta pl_ladder
    lda #$00
    sta pl_vy_lo
    sta pl_vy_hi
@lad_stay:
    lda pl_ladder
    beq @do_gravity
    ; Climb UP/DOWN on ladder!
    lda pad1
    and #BTN_UP
    beq @lad_dn
    lda pl_y
    sec
    sbc #$02
    cmp #48
    bcc @lad_jmp
    sta pl_y
    ; Check if feet (pl_y + 15) just cleared the top of the ladder -> snap cleanly ONTO platform!
    lda pl_x_lo
    clc
    adc #$08
    sta tmp0
    lda pl_x_hi
    adc #$00
    sta tmp1
    lda pl_y
    clc
    adc #14
    sta tmp2
    jsr plat_col_at
    cmp #$03
    beq @lad_jmp
    ; Reached top! Snap Kael right onto the platform top cleanly!
    lda pl_y
    clc
    adc #$04
    and #$F0
    sta pl_y
    lda #$00
    sta pl_ladder
    sta pl_vy_lo
    sta pl_vy_hi
    lda #$01
    sta pl_ground
    jmp @chk_shoot
@lad_dn:
    lda pad1
    and #BTN_DOWN
    beq @lad_jmp
    lda pl_y
    clc
    adc #$02
    cmp #177
    bcs @lad_floor
    sta pl_y
    jmp @lad_jmp
@lad_floor:
    lda #176
    sta pl_y
    lda #$00
    sta pl_ladder
    lda #$01
    sta pl_ground
    jmp @chk_shoot
@lad_jmp:
    ; Jump off ladder with A
    lda pad1_new
    and #BTN_A
    bne @lad_do_jmp
    jmp @chk_shoot
@lad_do_jmp:
    lda #$00
    sta pl_ladder
    jmp @trigger_jump

@not_on_lad:
    lda #$00
    sta pl_ladder

    ; --- Gravity & Variable-Height Jump (FIXED: no infinite moon-jump!) ---
@do_gravity:
    lda pl_ground
    beq @in_air
    lda pad1_new
    and #BTN_A
    beq @apply_y
@trigger_jump:
    lda #$00
    sta pl_ground
    lda #$80
    sta pl_vy_lo
    lda #$FB            ; -4.5 px/frame crisp Mega Man jump!
    sta pl_vy_hi
    lda #SFX_MOVE
    jsr call_audio_play_sfx
    jmp @apply_y

@in_air:
    ; Cut jump height early ONCE if A released while rising faster than -2 ($FE)!
    lda pl_vy_hi
    bpl @add_grav       ; already falling (>= 0)
    cmp #$FE            ; signed: $FE(-2) or $FF(-1) -> already slow, DO NOT re-clamp!
    bcs @add_grav
    lda pad1
    and #BTN_A
    bne @add_grav
    lda #$FE            ; cleanly trim fast upward launch to -2 once!
    sta pl_vy_hi
    lda #$00
    sta pl_vy_lo
@add_grav:
    ; Gravity += $00.40 per frame (max fall +5 px/frame)
    lda pl_vy_lo
    clc
    adc #$40
    sta pl_vy_lo
    lda pl_vy_hi
    adc #$00
    bpl @chk_term
    sta pl_vy_hi
    jmp @apply_y
@chk_term:
    cmp #$05
    bcc @st_vy
    lda #$05
@st_vy:
    sta pl_vy_hi

@apply_y:
    lda pl_y
    clc
    adc pl_vy_hi
    cmp #48
    bcs @y_top_ok
    lda #48
    sta pl_y
    lda #$00
    sta pl_vy_hi
    jmp @chk_floor
@y_top_ok:
    sta pl_y

@chk_floor:
    ; Only land on solid/platforms when falling (pl_vy_hi >= 0)
    lda pl_vy_hi
    bmi @in_air_now
    ; Check feet at (x+8, y+16)
    lda pl_x_lo
    clc
    adc #$08
    sta tmp0
    lda pl_x_hi
    adc #$00
    sta tmp1
    lda pl_y
    clc
    adc #16
    sta tmp2
    jsr plat_col_at
    cmp #$04            ; Molten Slag Pit!
    beq @hit_slag
    cmp #$01            ; Solid floor
    beq @land_snap
    cmp #$02            ; One-way Steel Girder!
    beq @land_plat
    cmp #$03            ; Top of Ladder is standable!
    beq @land_plat
@in_air_now:
    lda #$00
    sta pl_ground
    jmp @chk_shoot

@land_plat:
    ; Only snap to one-way girder if feet are near top 6px of tile
    lda pl_y
    and #$0F
    cmp #$06
    bcs @in_air_now
@land_snap:
    lda pl_y
    and #$F0            ; snap cleanly onto 16px platform top!
    sta pl_y
    lda #$00
    sta pl_vy_lo
    sta pl_vy_hi
    lda #$01
    sta pl_ground
    jmp @chk_shoot

@hit_slag:
    ; Bounce Kael safely out of molten slag with 1 damage!
    lda #$FA            ; big rescue bounce upward
    sta pl_vy_hi
    lda #$00
    sta pl_ground
    jsr plat_hurt_player

    ; --- Shooting: Tap B = Pulse Shot | Hold B & Release = Charged Focus Beam! ---
@chk_shoot:
    lda pad1
    and #BTN_B
    beq @b_released
    ; B held -> increment charge up to 32!
    lda pl_charge
    cmp #32
    bcs @chk_tap_b
    inc pl_charge
@chk_tap_b:
    lda pad1_new
    and #BTN_B
    beq @sh_done
    ; Fire standard Pulse Shot immediately on press!
    lda #$01
    jsr plat_fire_bullet
    rts

@b_released:
    lda pl_charge
    cmp #26
    bcc @rst_chg
    ; RELEASED AT FULL CHARGE -> FIRE PIERCING FOCUS BEAM (power 3)!
    lda #$03
    jsr plat_fire_bullet
@rst_chg:
    lda #$00
    sta pl_charge
@sh_done:
    rts

; Fire Player Bullet (A = power 1 or 3; aims UP if holding UP!)
plat_fire_bullet:
    sta tmp4
    lda pl_shoot_cd
    beq @ok_cd
    rts
@ok_cd:
    lda #$08
    sta pl_shoot_cd
    ldx #$00
@find:
    lda pb_act,x
    beq @slot
    inx
    cpx #MAX_PBUL
    bne @find
    rts
@slot:
    lda #$01
    sta pb_act,x
    lda tmp4
    sta pb_pow,x
    lda pl_x_lo
    clc
    adc #$04
    sta pb_x_lo,x
    lda pl_x_hi
    adc #$00
    sta pb_x_hi,x
    lda pl_y
    clc
    adc #$04
    sta pb_y,x
    ; Aim straight UP if holding UP (perfect for shooting Overhead Crane Crates!)
    lda pad1
    and #BTN_UP
    beq @aim_h
    lda #$00
    sta pb_dx,x
    lda #$FB            ; -5 px/frame upward!
    sta pb_dy,x
    jmp @sh_sfx
@aim_h:
    lda #$00
    sta pb_dy,x
    lda pl_dir
    bne @aim_l
    lda #$05            ; +5 right
    sta pb_dx,x
    jmp @sh_sfx
@aim_l:
    lda #$FB            ; -5 left
    sta pb_dx,x
@sh_sfx:
    lda tmp4
    cmp #$03
    beq @foc_sfx
    lda #SFX_SHOT
    jmp call_audio_play_sfx
@foc_sfx:
    lda #SFX_COMPASS
    jmp call_audio_play_sfx

; ---------------------------------------------------------------------
; 512px QUARRY ARENA COLLISION LOOKUP: (tmp0/tmp1 = world X, tmp2 = Y)
; Returns A = 0:air, 1:solid, 2:girder, 3:ladder, 4:slag
; ---------------------------------------------------------------------
plat_col_at:
    lda tmp2
    cmp #32
    bcc @sol
    cmp #239
    bcs @sol
    ; my = (y - 32) >> 4 (0..12); index = my * 32 + mx (0..415)
    sec
    sbc #32
    lsr a
    lsr a
    lsr a
    lsr a               ; A = my (0..12)
    ; 16-bit offset = my * 32 -> shift left 5
    sta ptr2
    lda #$00
    sta ptr2+1
    asl ptr2
    rol ptr2+1
    asl ptr2
    rol ptr2+1
    asl ptr2
    rol ptr2+1
    asl ptr2
    rol ptr2+1
    asl ptr2
    rol ptr2+1
    ; mx = world_x >> 4 (0..31)
    lda tmp0
    lsr a
    lsr a
    lsr a
    lsr a
    ldy tmp1
    beq @mx_ok
    ora #$10
@mx_ok:
    clc
    adc ptr2
    sta ptr2
    lda ptr2+1
    adc #$00
    sta ptr2+1
    ; Add quarry_col base
    lda ptr2
    clc
    adc #<quarry_col
    sta ptr2
    lda ptr2+1
    adc #>quarry_col
    sta ptr2+1
    ldy #$00
    lda (ptr2),y
    rts
@sol:
    lda #$01
    rts

; ---------------------------------------------------------------------
; SMOOTH 512px CAMERA TRACKING (`cam_x` = 0..255)
; ---------------------------------------------------------------------
plat_update_camera:
    ; target = clamp(pl_x - 120, 0, 255)
    lda pl_x_lo
    sec
    sbc #120
    sta tmp0
    lda pl_x_hi
    sbc #$00
    bmi @cam_zero
    bne @cam_max
    lda tmp0
    sta cam_x
    rts
@cam_zero:
    lda #$00
    sta cam_x
    rts
@cam_max:
    lda #255
    sta cam_x
    rts

; ---------------------------------------------------------------------
; UPDATE PLAYER BULLETS (vs. Crane Crates, Saw-Drones & FERRO-MAW Vent!)
; ---------------------------------------------------------------------
plat_update_bullets:
    ldx #$00
@lp:
    lda pb_act,x
    bne @act
    jmp @next
@act:
    ; Move 16-bit X
    lda pb_dx,x
    bpl @dx_pos
    clc
    adc pb_x_lo,x
    sta pb_x_lo,x
    bcs @mv_y
    dec pb_x_hi,x
    bmi @kill_t
    jmp @mv_y
@dx_pos:
    clc
    adc pb_x_lo,x
    sta pb_x_lo,x
    bcc @chk_rmax
    inc pb_x_hi,x
@chk_rmax:
    lda pb_x_hi,x
    cmp #$02
    bcs @kill_t
@mv_y:
    lda pb_y,x
    clc
    adc pb_dy,x
    sta pb_y,x
    cmp #36
    bcc @kill_t
    cmp #224
    bcc @chk_objs
@kill_t:
    jmp @kill

@chk_objs:
    ; 1. Check hit against 2 Hanging Overhead Crane Crates!
    ldy #$00
@cr_lp:
    lda cr_state,y
    bne @cr_nx          ; only shootable while hanging (state 0)
    lda pb_x_hi,x
    cmp cr_x_hi,y
    bne @cr_nx
    lda pb_x_lo,x
    sec
    sbc cr_x_lo,y
    clc
    adc #$06
    cmp #22
    bcs @cr_nx
    lda pb_y,x
    sec
    sbc cr_y,y
    clc
    adc #$06
    cmp #22
    bcs @cr_nx
    ; RELEASE CRANE CRATE!
    lda #$01
    sta cr_state,y
    lda #$00
    sta pb_act,x
    txa
    pha
    lda #SFX_EJECT
    jsr call_audio_play_sfx
    pla
    tax
    jmp @next
@cr_nx:
    iny
    cpy #$02
    bne @cr_lp

    ; 2. Check hit against Rolling Saw-Drones AND Falling Slag Rocks (both shootable!)
    ldy #$00
@hz_lp:
    lda haz_act,y
    cmp #$01            ; active moving hazard (skip ceiling telegraph state 2)
    bne @hz_nx
    lda pb_x_hi,x
    cmp haz_x_hi,y
    bne @hz_nx
    lda pb_x_lo,x
    sec
    sbc haz_x_lo,y
    clc
    adc #$06
    cmp #20
    bcs @hz_nx
    lda pb_y,x
    sec
    sbc haz_y,y
    clc
    adc #$06
    cmp #20
    bcs @hz_nx
    lda #$00
    sta haz_act,y
    sta pb_act,x
    txa
    pha
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
    pla
    tax
    jmp @next
@hz_nx:
    iny
    cpy #MAX_HAZ
    bne @hz_lp

    ; 3. Phase-Based Weak-Point Collision on FERRO-MAW!
    lda boss_state
    cmp #$03            ; already dying?
    bne @not_dying_b
    jmp @next
@not_dying_b:
    ; Respect brief hit-flash invuln so 1 burst never skips a whole phase!
    lda boss_hit_fl
    beq @can_hit_boss
    jmp @next
@can_hit_boss:

    ; Check which Phase we are in:
    ;   Phase 0 (PH:1): Target is Glowing Tail Segments (#3 & #4, lags 23 & 29)!
    ;   Phase 1 (PH:2): Target is Glowing Dorsal Heat-Vent (#1, lag 11)!
    ;   Phase 2 (PH:3): Body is blown off -> Target is the Exposed 32x32 Head!
    lda boss_phase
    cmp #$02
    bne @not_p3_hit
    jmp @chk_head_hit
@not_p3_hit:
    cmp #$01
    beq @chk_vent_p2

    ; --- PHASE 1 (boss_phase == 0): Check Glowing Rear Tail Segments (#3 lag 23, #4 lag 29) ---
    lda #23
    jsr @chk_seg_hit
    bcs @tail_hit
    lda #29
    jsr @chk_seg_hit
    bcc @chk_head_armor
@tail_hit:
    lda #$00
    sta pb_act,x
    lda pb_pow,x        ; 1 Pulse or 3 Focus (x2 if Crane Staggered!)
    asl a               ; 2 Pulse / 6 Focus
    ldy boss_state
    cpy #$02
    bne @th_dmg
    asl a
@th_dmg:
    sta tmp4
    txa
    pha
    lda tmp4
    jsr boss_take_damage
    pla
    tax
    jmp @next

    ; --- PHASE 2 (boss_phase == 1): Check Glowing Dorsal Heat-Vent (Segment #1, lag 11) ---
@chk_vent_p2:
    lda #11
    jsr @chk_seg_hit
    bcc @chk_head_armor
    lda #$00
    sta pb_act,x
    lda pb_pow,x        ; 1 Pulse or 3 Focus
    asl a               ; 2 Pulse / 6 Focus
    ldy boss_state
    beq @v2_dmg
    clc
    adc #$02            ; bonus damage when clamped/staggered!
@v2_dmg:
    sta tmp4
    txa
    pha
    lda tmp4
    jsr boss_take_damage
    pla
    tax
    jmp @next

@chk_head_armor:
    ; In Phase 1 & 2, the 32x32 Drill Head is ARMORED (shots clink off unless Crane-Staggered!)
    lda pb_x_lo,x
    sec
    sbc fm_hx_lo
    sta tmp0
    lda pb_x_hi,x
    sbc fm_hx_hi
    bne @next_tramp
    lda tmp0
    cmp #34
    bcs @next_tramp
    lda pb_y,x
    sec
    sbc fm_hy
    clc
    adc #$06
    cmp #36
    bcs @next_tramp
    lda #$00
    sta pb_act,x
    lda boss_state
    cmp #$02            ; Crane-Staggered? Jaw jammed open -> deals 2 dmg!
    bne @head_clink
    txa
    pha
    lda #$02
    jsr boss_take_damage
    pla
    tax
    jmp @next
@head_clink:
    txa
    pha
    lda #SFX_MOVE       ; metallic armor clink!
    jsr call_audio_play_sfx
    pla
    tax
@next_tramp:
    jmp @next

@chk_head_hit:
    ; --- PHASE 3 (boss_phase == 2): Armor shattered! Shoot the 32x32 Exposed Head! ---
    lda pb_x_lo,x
    sec
    sbc fm_hx_lo
    sta tmp0
    lda pb_x_hi,x
    sbc fm_hx_hi
    beq @hx_p
    cmp #$FF
    bne @h3_miss
    lda tmp0
    cmp #250
    bcc @h3_miss
    jmp @hy_chk
@hx_p:
    lda tmp0
    cmp #34
    bcs @h3_miss
@hy_chk:
    lda pb_y,x
    sec
    sbc fm_hy
    clc
    adc #$06
    cmp #36
    bcc @h3_hit
@h3_miss:
    jmp @next
@h3_hit:
    lda #$00
    sta pb_act,x
    lda pb_pow,x        ; 1 Pulse / 3 Focus (x2 when staggered!)
    ldy boss_state
    cpy #$02
    bne @hd_go
    asl a
@hd_go:
    sta tmp4
    txa
    pha
    lda tmp4
    jsr boss_take_damage
    pla
    tax
    jmp @next

; Helper: Check bullet X against trail segment at lag A (returns C=1 if hit!)
@chk_seg_hit:
    sta tmp3
    lda fm_hist_idx
    sec
    sbc tmp3
    and #31
    tay
    lda pb_x_lo,x
    sec
    sbc fm_hist_xlo,y
    sta tmp0
    lda pb_x_hi,x
    sbc fm_hist_xhi,y
    beq @sx_p
    cmp #$FF
    bne @s_miss
    lda tmp0
    cmp #246
    bcc @s_miss
    jmp @sy_chk
@sx_p:
    lda tmp0
    cmp #24
    bcs @s_miss
@sy_chk:
    ; Segment arches ~10-20px above fm_hist_y -> check generous vertical band [-24..+10]
    lda fm_hist_y,y
    sec
    sbc #14
    sta tmp2
    lda pb_y,x
    sec
    sbc tmp2
    clc
    adc #10
    cmp #32
    bcs @s_miss
    sec                 ; HIT!
    rts
@s_miss:
    clc
    rts

@kill:
    lda #$00
    sta pb_act,x
@next:
    inx
    cpx #MAX_PBUL
    beq @done
    jmp @lp
@done:
    rts

; Apply A damage to Ferro-Maw with HARD PHASE GATES (so you experience all 3 phases!)
;   Phase 0 -> clamps at 44 HP & explodes off Tail Segments -> enters Phase 1!
;   Phase 1 -> clamps at 20 HP & explodes off Mid-Body Vent -> enters Phase 2!
;   Phase 2 -> drops to 0 HP -> Chain-Explosion Death & Victory!
boss_take_damage:
    sta tmp0
    lda #12             ; 12-frame hit-flash / anti-insta-kill invuln!
    sta boss_hit_fl
    lda #$01
    sta hud_dirty
    lda boss_hp
    sec
    sbc tmp0
    bcs @not_neg
    lda #$00
@not_neg:
    ; Check hard phase boundary gates!
    ldy boss_phase
    bne @chk_p1_gate
    ; Currently Phase 0 (PH:1): clamp cleanly at 44 HP to transition into Phase 1 (PH:2)!
    cmp #45
    bcs @store_hp
    lda #44
    sta boss_hp
    lda #$01
    sta boss_phase
    lda #20
    sta boss_hit_fl     ; dramatic phase-break flash!
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

@chk_p1_gate:
    cpy #$01
    bne @chk_p2_die
    ; Currently Phase 1 (PH:2): clamp cleanly at 20 HP to transition into Phase 2 (PH:3)!
    cmp #21
    bcs @store_hp
    lda #20
    sta boss_hp
    lda #$02
    sta boss_phase
    lda #24
    sta boss_hit_fl     ; dramatic armor-shatter flash!
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

@chk_p2_die:
    ; Currently Phase 2 (PH:3): hitting 0 HP triggers Chain-Explosion Victory!
    cmp #$00
    bne @store_hp
    sta boss_hp
    lda #$03
    sta boss_state
    lda #90
    sta boss_tmr
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

@store_hp:
    sta boss_hp
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

; ---------------------------------------------------------------------
; OVERHEAD HANGING CRANE CRATES (Shoot to drop into Ferro-Maw's Jaw!)
; ---------------------------------------------------------------------
plat_update_crates:
    ldx #$00
@lp:
    lda cr_state,x
    beq @nx             ; 0 = hanging safely
    cmp #$01
    bne @respawn
    ; 1 = Falling fast!
    lda cr_y,x
    clc
    adc #$04
    sta cr_y,x
    cmp #200
    bcc @chk_boss_hit
    ; Smashed into slag pit -> cooldown respawn
    lda #$02
    sta cr_state,x
    lda #180
    sta cr_tmr,x
    txa
    pha
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
    pla
    tax
    jmp @nx

@chk_boss_hit:
    lda boss_state
    cmp #$03
    beq @nx
    ; Check crate vs Ferro-Maw 32x32 Head!
    lda cr_x_hi,x
    cmp fm_hx_hi
    bne @nx
    lda cr_x_lo,x
    sec
    sbc fm_hx_lo
    clc
    adc #$10
    cmp #44
    bcs @nx
    lda cr_y,x
    sec
    sbc fm_hy
    clc
    adc #$10
    cmp #44
    bcs @nx
    ; CRATE JAMMED INTO FERRO-MAW'S ROTARY DRILL!! HUGE 6 DMG + STAGGER!
    lda #$02
    sta cr_state,x
    lda #200
    sta cr_tmr,x
    lda #$02            ; State 2 = CRATE STAGGER (90 frames!)
    sta boss_state
    lda #90
    sta boss_tmr
    txa
    pha
    lda #$06
    jsr boss_take_damage
    pla
    tax
    jmp @nx

@respawn:
    dec cr_tmr,x
    bne @nx
    lda #$00
    sta cr_state,x
    lda #64
    sta cr_y,x
@nx:
    inx
    cpx #$02
    beq @cr_done
    jmp @lp
@cr_done:
    rts

; ---------------------------------------------------------------------
; COLOSSUS BOSS 1 AI: FERRO-MAW (3-Phase Multi-Segment Quarry Wyrm!)
; ---------------------------------------------------------------------
plat_update_ferromaw:
    lda boss_hit_fl
    beq @nhf
    dec boss_hit_fl
@nhf:
    lda boss_state
    cmp #$03
    bne @not_dying
    ; --- State 3: Glorious Chain-Explosion Death Sequence! ---
    lda boss_tmr
    and #$07
    bne @dec_die
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
@dec_die:
    dec boss_tmr
    bne @die_wait
    ; VICTORY -> Launch Boss 1 Aftermath Manga Panel!
    lda #STATE_BOSS_VICTORY
    sta game_state
@die_wait:
    rts

@not_dying:
    cmp #$02
    bne @not_stagger
    ; --- State 2: Staggered by Crane Crate (trembles, jaw & vent wide open!) ---
    dec boss_tmr
    beq @end_stagger
    jmp @chk_touch_p
@end_stagger:
    lda #$00
    sta boss_state
    lda #120
    sta boss_tmr
    rts

@not_stagger:
    cmp #$01
    bne @do_sweep
    ; --- State 1: Clamped into Pillar Recharging (Glowing Dorsal Vent OPEN!) ---
    dec boss_tmr
    beq @end_clamp
    jmp @chk_touch_p
@end_clamp:
    lda #$00
    sta boss_state
    lda #120
    sta boss_tmr
    ; Reverse direction & pick fresh sweep height!
    lda boss_dir
    eor #$01
    sta boss_dir
    jmp @chk_touch_p

@do_sweep:
    ; --- State 0: Sweeping Quarry Eruption across 512px Arena! ---
    ; Speed scales by Phase: Ph0=2px, Ph1=3px, Ph2=4px!
    lda boss_phase
    clc
    adc #$02
    sta tmp4

    lda boss_dir
    bne @move_r
    ; Surging LEFT across 512px arena
    lda fm_hx_lo
    sec
    sbc tmp4
    sta fm_hx_lo
    bcs @chk_l_turn
    dec fm_hx_hi
@chk_l_turn:
    lda fm_hx_hi
    bne @move_y
    lda fm_hx_lo
    cmp #28
    bcs @move_y
    lda #$01
    sta boss_dir
    jsr @pick_new_ty
    jmp @move_y

@move_r:
    ; Surging RIGHT across 512px arena
    lda fm_hx_lo
    clc
    adc tmp4
    sta fm_hx_lo
    bcc @chk_r_turn
    inc fm_hx_hi
@chk_r_turn:
    lda fm_hx_hi
    beq @move_y
    lda fm_hx_lo
    cmp #<452           ; 452 = $01C4
    bcc @move_y
    lda #$00
    sta boss_dir
    jsr @pick_new_ty

@move_y:
    ; Smoothly undulate toward target tier fm_ty
    lda fm_hy
    cmp fm_ty
    beq @rec_hist
    bcc @hy_dn
    dec fm_hy
    jmp @rec_hist
@hy_dn:
    inc fm_hy

@rec_hist:
    ; Push Head position into 32-entry trail ring buffer EVERY FRAME for tight connected body!
    inc fm_hist_idx
    lda fm_hist_idx
    and #31
    sta fm_hist_idx
    tax
    ; Anchor tail trail cleanly at the REAR of Ferro-Maw's 32x32 head!
    lda boss_dir
    bne @hist_r
    ; Moving LEFT -> rear of head is fm_hx + 20
    lda fm_hx_lo
    clc
    adc #20
    sta fm_hist_xlo,x
    lda fm_hx_hi
    adc #$00
    sta fm_hist_xhi,x
    jmp @hist_y
@hist_r:
    ; Moving RIGHT -> rear of head is fm_hx - 4
    lda fm_hx_lo
    sec
    sbc #$04
    sta fm_hist_xlo,x
    lda fm_hx_hi
    sbc #$00
    sta fm_hist_xhi,x
@hist_y:
    lda fm_hy
    clc
    adc #$08            ; vertically centered behind 32x32 head
    sta fm_hist_y,x

@haz_tick:
    ; Periodically spawn Slag Rocks (Phase 0+) & Rolling Saw-Drones (Phase 1+)!
    dec boss_tmr
    bne @chk_spawn
    ; Transition into State 1 (Clamp & Open Heat-Vent for 100 frames!)
    lda #$01
    sta boss_state
    lda #100
    sta boss_tmr
    lda #SFX_DASH
    jsr call_audio_play_sfx
    jmp @chk_touch_p

@chk_spawn:
    lda boss_tmr
    cmp #60
    beq @sp_slag
    cmp #25
    bne @chk_touch_p
    lda boss_phase
    beq @chk_touch_p
    jsr plat_spawn_sawdrone
    jmp @chk_touch_p
@sp_slag:
    jsr plat_spawn_slag

@chk_touch_p:
    ; Check collision between Ferro-Maw's 32x32 Rotary Drill Head and Kael
    lda pl_x_lo
    sec
    sbc fm_hx_lo
    sta tmp0
    lda pl_x_hi
    sbc fm_hx_hi
    bne @no_hit
    lda tmp0
    cmp #24
    bcs @no_hit
    lda pl_y
    sec
    sbc fm_hy
    clc
    adc #$06
    cmp #28
    bcs @no_hit
    jmp plat_hurt_player
@no_hit:
    rts

@pick_new_ty:
    lda rng_lo
    and #$03
    tax
    lda fm_tier_y,x
    sta fm_ty
    rts

fm_tier_y: .byte 72, 108, 144, 168

; ---------------------------------------------------------------------
; HAZARDS: FALLING SLAG ROCKS & ROLLING SAW-DRONES
; ---------------------------------------------------------------------
plat_spawn_slag:
    ldx #$00
@f: lda haz_act,x
    beq @ok
    inx
    cpx #MAX_HAZ
    bne @f
    rts
@ok:
    lda #$02            ; State 2 = 30-frame Ceiling Rumble Warning Telegraph!
    sta haz_act,x
    lda #$01
    sta haz_type,x      ; 1 = Falling Slag Rock
    ; Pick scattered X across the visible cavern (never sniping Kael's exact head!)
    lda rng_lo
    and #$7F            ; 0..127
    clc
    adc #48             ; 48..175 offset from cam_x
    clc
    adc cam_x
    sta haz_x_lo,x
    lda #$00
    adc #$00
    sta haz_x_hi,x
    lda #48
    sta haz_y,x
    lda #30             ; 30-frame ceiling warning timer stored in haz_dx!
    sta haz_dx,x
    lda #$02            ; Fair readable 2px/frame fall speed
    sta haz_dy,x
    rts

plat_spawn_sawdrone:
    ldx #$00
@f: lda haz_act,x
    beq @ok
    inx
    cpx #MAX_HAZ
    bne @f
    rts
@ok:
    lda #$01
    sta haz_act,x
    lda #$02
    sta haz_type,x      ; 2 = Rolling Saw-Drone along catwalk floor!
    lda fm_hx_lo
    sta haz_x_lo,x
    lda fm_hx_hi
    sta haz_x_hi,x
    lda #176
    sta haz_y,x
    lda boss_dir
    bne @sd_r
    lda #$FE            ; -2 left
    sta haz_dx,x
    jmp @sd_y
@sd_r:
    lda #$02            ; +2 right
    sta haz_dx,x
@sd_y:
    lda #$00
    sta haz_dy,x
    rts

plat_update_hazards:
    ldx #$00
@lp:
    lda haz_act,x
    bne @h_on
    jmp @nx
@h_on:
    cmp #$02            ; Ceiling Rumble Telegraph?
    bne @h_move
    dec haz_dx,x
    bne @nx_tramp
    lda #$01            ; Telegraph done -> drop rock!
    sta haz_act,x
    lda #$00
    sta haz_dx,x
@nx_tramp:
    jmp @nx
@h_move:
    ; Move X
    lda haz_dx,x
    beq @mv_y
    bpl @dx_p
    clc
    adc haz_x_lo,x
    sta haz_x_lo,x
    bcs @mv_y
    dec haz_x_hi,x
    bmi @kill
    jmp @mv_y
@dx_p:
    clc
    adc haz_x_lo,x
    sta haz_x_lo,x
    bcc @mv_y
    inc haz_x_hi,x
    lda haz_x_hi,x
    cmp #$02
    bcs @kill
@mv_y:
    lda haz_y,x
    clc
    adc haz_dy,x
    sta haz_y,x
    cmp #212
    bcs @kill
    ; Check hit player
    lda pl_x_hi
    cmp haz_x_hi,x
    bne @nx
    lda pl_x_lo
    sec
    sbc haz_x_lo,x
    clc
    adc #$08
    cmp #18
    bcs @nx
    lda pl_y
    sec
    sbc haz_y,x
    clc
    adc #$08
    cmp #18
    bcs @nx
    txa
    pha
    jsr plat_hurt_player
    pla
    tax
@kill:
    lda #$00
    sta haz_act,x
@nx:
    inx
    cpx #MAX_HAZ
    beq @hz_done
    jmp @lp
@hz_done:
    rts

plat_hurt_player:
    lda pl_invuln
    bne @ign
    lda #45
    sta pl_invuln
    lda #$01
    sta hud_dirty
    dec pl_hp
    beq @player_die
    lda #SFX_DASH
    jmp call_audio_play_sfx
@player_die:
    ; Fair retry right back at the Vault door in Rust Canyon!
    lda #STATE_OVERWORLD
    sta game_state
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@ign:
    rts

; ---------------------------------------------------------------------
; PLATFORMER HUD UPDATE (Kael HP + Boss HP Bar + Phase Number)
; ---------------------------------------------------------------------
plat_update_hud:
    lda hud_dirty
    bne @do
    rts
@do:
    lda #$00
    sta hud_dirty

    ; Kael HP pips at $2026..$202B (6 pips)
    ldx #$00
@kp:
    txa
    pha
    cmp pl_hp
    bcc @kf
    lda #$0A
    jmp @kq
@kf: lda #$09
@kq: sta tmp0
    txa
    clc
    adc #$26
    tay
    ldx #$20
    lda tmp0
    jsr vram_queue_byte
    pla
    tax
    inx
    cpx #$06
    bne @kp

    ; Ferro-Maw 8-pip Boss HP bar at $2037..$203E (64 HP -> each pip = 8 HP!)
    lda boss_hp
    clc
    adc #$07
    lsr a
    lsr a
    lsr a               ; ceil(boss_hp / 8) -> 0..8 pips!
    sta ptr1            ; store in ptr1 (vram_queue_byte clobbers tmp4!)

    ldx #$00
@bp:
    txa
    pha
    cmp ptr1
    bcc @bf
    lda #$0A
    jmp @bq
@bf: lda #$09
@bq: sta tmp0
    txa
    clc
    adc #$37
    tay
    ldx #$20
    lda tmp0
    jsr vram_queue_byte
    pla
    tax
    inx
    cpx #$08
    bne @bp

    ; Update Row 2 Phase Number + Tactical Hint ($2044..$205E = 27 chars!)
    ldy boss_phase
    lda ph_hint_lo,y
    sta ptr0
    lda ph_hint_hi,y
    sta ptr0+1
    ; Queue 27 bytes as one fast contiguous VRAM packet!
    ldx vram_len
    cpx #62
    bcs @hud_done
    lda #$20
    sta vram_buf,x
    inx
    lda #$44
    sta vram_buf,x
    inx
    lda #27
    sta vram_buf,x
    inx
    ldy #$00
@hl:
    lda (ptr0),y
    sta vram_buf,x
    inx
    iny
    cpy #27
    bne @hl
    lda #$00
    sta vram_buf,x
    stx vram_len
@hud_done:
    rts

; ---------------------------------------------------------------------
; PLATFORMER SPRITE RENDERER
;   Slot 0: Sprite-0 Split Bar (x=8, y=23, tile=$3F, attr=$20) — ALWAYS FIRST!
;   Then: Kael, Focus/Pulse Shots, Crane Crates, Hazards, FERRO-MAW 32x32 Head + 5 Segments!
; ---------------------------------------------------------------------
plat_draw_all:
    ; 0. MANDATORY SPRITE-0 SPLIT BAR at (x=8, y=23) overlapping HUD row 3 divider!
    lda #$08
    sta tmp0
    lda #23
    sta tmp1
    lda #$3F
    sta tmp2
    lda #$20            ; behind BG, opaque hit!
    sta tmp3
    jsr oam_push

    ; 1. Draw Pilot Kael (blinks if invulnerable; flashes cyan when Focus Beam charged!)
    lda pl_invuln
    and #$04
    bne @skip_kael
    lda pl_x_lo
    ldy pl_x_hi
    jsr world_to_screen_x
    bcs @skip_kael
    sta tmp0
    lda pl_y
    sta tmp1
    lda pl_ground
    beq @k_jmp
    lda pad1
    and #(BTN_LEFT | BTN_RIGHT)
    beq @k_std
    lda pl_anim
    and #$08
    bne @k_run
@k_std:
    lda #$00
    jmp @k_at
@k_run:
    lda #$04
    jmp @k_at
@k_jmp:
    lda #$08
@k_at:
    sta tmp2
    lda #$00            ; palette 0 (Blue-Steel)
    ldy pl_charge
    cpy #26
    bcc @k_nf
    lda frame_lo
    and #$04
    beq @k_nf
    lda #$03            ; charged Focus Beam glow!
@k_nf:
    ldy pl_dir
    beq @k_push
    ora #$40            ; H-flip facing left
@k_push:
    sta tmp3
    jsr oam_push_16x16
@skip_kael:

    ; 2. Draw Overhead Hanging Crane Crates (2 crates)
    ldx #$00
@cr_lp:
    lda cr_state,x
    cmp #$02            ; respawning/invisible?
    beq @cr_nx
    lda cr_x_lo,x
    ldy cr_x_hi,x
    jsr world_to_screen_x
    bcs @cr_nx
    sta tmp0
    lda cr_y,x
    sta tmp1
    lda #$28
    sta tmp2
    lda #$01            ; bronze-steel crate
    sta tmp3
    txa
    pha
    jsr oam_push_16x16
    pla
    tax
@cr_nx:
    inx
    cpx #$02
    bne @cr_lp

    ; 3. Draw Player Bullets (Pulse Shot vs 16x8 Piercing Focus Beam!)
    ldx #$00
@pb_lp:
    lda pb_act,x
    beq @pb_nx
    lda pb_x_lo,x
    ldy pb_x_hi,x
    jsr world_to_screen_x
    bcs @pb_nx
    sta tmp0
    lda pb_y,x
    sta tmp1
    lda pb_pow,x
    cmp #$03
    beq @pb_foc
    lda #$2C
    jmp @pb_dr
@pb_foc:
    lda #$2D
@pb_dr:
    sta tmp2
    lda #$03
    sta tmp3
    txa
    pha
    jsr oam_push
    pla
    tax
@pb_nx:
    inx
    cpx #MAX_PBUL
    bne @pb_lp

    ; 4. Draw Hazards (Falling Slag Rocks & Rolling Saw-Drones)
    ldx #$00
@hz_lp:
    lda haz_act,x
    beq @hz_nx
    lda haz_x_lo,x
    ldy haz_x_hi,x
    jsr world_to_screen_x
    bcs @hz_nx
    sta tmp0
    lda haz_y,x
    sta tmp1
    lda haz_type,x
    cmp #$02
    beq @hz_saw
    lda #$2E            ; Slag Boulder (vibrates & flashes gold during ceiling telegraph!)
    sta tmp2
    lda #$02
    ldy haz_act,x
    cpy #$02
    bne @sl_dr
    ; Telegraph wobble +/- 1px & bright gold flash!
    lda frame_lo
    and #$02
    clc
    adc tmp0
    sta tmp0
    lda #$03
@sl_dr:
    sta tmp3
    txa
    pha
    jsr oam_push
    pla
    tax
    jmp @hz_nx
@hz_saw:
    lda #$24            ; Rolling Saw-Drone 16x16!
    sta tmp2
    lda #$02
    ldy frame_lo
    tya
    and #$04
    beq @sw_n
    lda #$42            ; spin flip!
    jmp @sw_p
@sw_n:
    lda #$02
@sw_p:
    sta tmp3
    txa
    pha
    jsr oam_push_16x16
    pla
    tax
@hz_nx:
    inx
    cpx #MAX_HAZ
    bne @hz_lp

    ; 5. Draw COLOSSUS FERRO-MAW: 32x32 Rotary-Drill Head FIRST (never clipped by 8-spr limit!),
    ;    then 4 sinuous undulating 16x16 body segments (with Glowing Heat-Vent weak point)!
    jsr draw_ferromaw_head
    jmp draw_ferromaw_body

; Convert 16-bit world X (A=lo, Y=hi) -> screen X in A (C=0 visible, C=1 offscreen)
world_to_screen_x:
    sec
    sbc cam_x
    pha
    tya
    sbc #$00
    bne @off
    pla
    cmp #244
    bcs @off2
    clc
    rts
@off:
    pla
@off2:
    sec
    rts

; Draw FERRO-MAW's Articulated Body Segments — physically SHRINKS as you destroy pieces!
;   Phase 0 (PH:1): All 5 segments intact! Rear Tail (#3 & #4) glow bright cyan-gold (shoot them!)
;   Phase 1 (PH:2): Tail blown off! 3 segments remain — Mid Dorsal Heat-Vent (#1) glows bright!
;   Phase 2 (PH:3): Mid-body blown off! Only smoking Neck Collar (#0) + Exposed 32x32 Head remain!
draw_ferromaw_body:
    ; Pick active segment count from boss_phase: Ph0=5, Ph1=3, Ph2=1
    ldy boss_phase
    lda phase_seg_cnt,y
    sta ptr1            ; ptr1 = segment limit (5, 3, or 1)
    ldx #$00
@seg_lp:
    cpx ptr1
    bcc @seg_draw
    rts
@seg_draw:
    lda fm_hist_idx
    sec
    sbc seg_lag_tbl,x
    and #31
    tay
    lda fm_hist_xlo,y
    pha
    lda fm_hist_xhi,y
    tay
    pla
    jsr world_to_screen_x
    bcs @seg_nx
    sta tmp0
    lda fm_hist_idx
    sec
    sbc seg_lag_tbl,x
    and #31
    tay
    lda fm_hist_y,y
    clc
    adc seg_yoff_tbl,x
    sta tmp1
    lda boss_state
    cmp #$03
    bne @seg_norm
    lda #$30
    sta tmp2
    lda #$02
    sta tmp3
    txa
    pha
    jsr oam_push
    pla
    tax
    jmp @seg_nx
@seg_norm:
    ; Highlight active weak-point segments in glowing Vent tile ($20) + cyan/gold palette!
    lda boss_phase
    bne @chk_p2_glow
    ; Phase 0: Rear Tail (#3 and #4) glow!
    cpx #$03
    bcs @seg_vent
    jmp @seg_armored
@chk_p2_glow:
    cmp #$01
    bne @seg_armored
    ; Phase 1: Mid Dorsal Vent (#1) glows!
    cpx #$01
    beq @seg_vent
@seg_armored:
    lda #$1C
    sta tmp2
    lda #$01
    jmp @seg_p
@seg_vent:
    lda #$20
    sta tmp2
    lda #$03
    lda frame_lo
    and #$08
    beq @sv_b
    lda #$02
    jmp @seg_p
@sv_b:
    lda #$03
@seg_p:
    ldy boss_hit_fl
    beq @seg_go
    lda #$02
@seg_go:
    sta tmp3
    txa
    pha
    jsr oam_push_16x16
    pla
    tax
@seg_nx:
    inx
    jmp @seg_lp

phase_seg_cnt: .byte 5, 3, 1
seg_lag_tbl:   .byte 5, 11, 17, 23, 29
seg_yoff_tbl:  .byte $FE, $F8, $F0, $EC, $F2

; Draw FERRO-MAW's Colossal 32x32 Armored Rotary-Drill Head (16 hardware sprites!)
; OR flashing Off-Screen Edge Warning Arrow (`<<` / `>>`) when head is offscreen!
draw_ferromaw_head:
    ; Compute signed 16-bit screen X = fm_hx - cam_x
    lda fm_hx_lo
    sec
    sbc cam_x
    sta ptr0            ; screen X lo
    lda fm_hx_hi
    sbc #$00
    sta ptr0+1          ; screen X hi (0 = onscreen, negative = left, >0 = right)
    beq @head_onscreen
    ; HEAD IS OFF-SCREEN! Flash Edge Warning Arrow at exact fm_hy!
    lda frame_lo
    and #$08
    beq @done
    lda ptr0+1
    bmi @warn_left
    ; Offscreen RIGHT -> draw ">>" at x=242
    lda #242
    sta tmp0
    lda fm_hy
    clc
    adc #$08
    sta tmp1
    lda #$2F
    sta tmp2
    lda #$42            ; H-flipped crimson warning arrow!
    sta tmp3
    jmp oam_push
@warn_left:
    lda #$06
    sta tmp0
    lda fm_hy
    clc
    adc #$08
    sta tmp1
    lda #$2F
    sta tmp2
    lda #$02
    sta tmp3
    jmp oam_push
@done:
    rts

@head_onscreen:
    ; Draw 4x4 grid of tiles ($0C..$1B) = 32x32 colossal rotary-drill head!
    ; Phase 0/1 = Bronze armored head; Phase 2 = Exposed glowing crimson/gold vulnerable head!
    lda #$01
    ldy boss_phase
    cpy #$02
    bne @h_arm
    lda frame_lo
    and #$08
    beq @h_exp
    lda #$03            ; Phase 3 glowing exposed head!
    jmp @hp_ok
@h_exp:
    lda #$02
    jmp @hp_ok
@h_arm:
    ldy boss_hit_fl
    beq @hp_ok
    lda #$02            ; Hit flash!
@hp_ok:
    ldy boss_dir
    beq @ha_ok
    ora #$40            ; H-flip facing RIGHT!
@ha_ok:
    sta tmp3            ; attr

    ldy #$00            ; tile index 0..15
@h_lp:
    ; Row = y >> 2, Col = y & 3
    tya
    and #$03
    sta tmp4            ; raw col 0..3
    lda boss_dir
    beq @c_norm
    lda #$03
    sec
    sbc tmp4            ; flipped col 3..0!
    sta tmp4
@c_norm:
    lda tmp4
    asl a
    asl a
    asl a               ; col * 8
    clc
    adc ptr0            ; + screen X
    bcs @h_skip         ; clipped past right edge 255
    cmp #248
    bcs @h_skip
    sta tmp0

    tya
    lsr a
    lsr a
    asl a
    asl a
    asl a               ; row * 8
    clc
    adc fm_hy
    sta tmp1

    tya
    clc
    adc #$0C            ; base tile $0C
    sta tmp2

    tya
    pha
    jsr oam_push
    pla
    tay
@h_skip:
    iny
    cpy #16
    bne @h_lp
    rts
