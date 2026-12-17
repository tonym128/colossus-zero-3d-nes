; =====================================================================
; COLOSSUS ZERO — FINAL BOSS 9: ZORATH-IX, THE UNMAKER (BANK16 @ $8000)
; Grand 4-Phase Cosmic Remix Finale! — Symphonic Cyber-Metal (Requiem Overdrive)
;   Phase 1 (64..49): Invert Left & Right Null Conduits to shatter Void Shield!
;   Phase 2 (48..33): Dodge Falling Reality Shards & snipe Prism Eye!
;   Phase 3 (32..17): Cosmic Danmaku Constellation Storm!
;   Phase 4 (16..1):  AEGIS STRIDER SKYLIGHT RESCUE!! Co-op Siege Beam Climax!
; =====================================================================

.segment "BANK16"

B9_MAX_HP = 64
; ZP: b_var0 = zorath_x, b_var1 = zorath_dir, b_var2 = pattern_tmr,
;     b_var3 = conduit_flags (bit0=Left inverted, bit1=Right inverted in Phase 1!),
;     b_var4 = spiral_angle, b_var5 = aegis_support_tmr (Phase 4 skylight rescue!)

b9_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr

    ldy #$00
@pl: lda b9_pals,y
    sta pal_buf,y
    iny
    cpy #32
    bne @pl

    ; HUD Rows 1..3
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$21
    sta PPUADDR
    lda #<b9_hud1
    sta ptr0
    lda #>b9_hud1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #<b9_hud2
    sta ptr0
    lda #>b9_hud2
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$60
    sta PPUADDR
    lda #$02
    ldx #32
@dv: sta PPUDATA
    dex
    bne @dv

    ; Cosmic Void Starfield + Floating Nexus Platforms!
    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$E4            ; mid-left platform (row 15)
    sta PPUADDR
    lda #$79
    ldx #$08
@p1: sta PPUDATA
    dex
    bne @p1

    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$F4            ; mid-right platform (row 15)
    sta PPUADDR
    lda #$79
    ldx #$08
@p2: sta PPUDATA
    dex
    bne @p2

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$22            ; main Nexus Floor (row 25)
    sta PPUADDR
    lda #$61
    ldx #28
@fl: sta PPUDATA
    dex
    bne @fl

    lda #B9_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase      ; 0..3 (4 EPIC PHASES!)
    sta boss_state
    sta boss_hit_fl
    sta b_var1
    sta b_var2
    sta b_var3          ; conduits inverted mask ($00 -> $03 unlocks Shield!)
    sta b_var4
    sta b_var5
    sta pl_invuln
    sta pl_vy_hi
    sta pl_shoot_cd
    sta scroll_x
    sta scroll_y
    lda #120
    sta pl_x_lo
    sta b_var0          ; Zorath-IX center X
    lda #184
    sta pl_y
    lda #$01
    sta pl_ground
    sta hud_dirty
    lda max_pilot_hp
    bne @ho
    lda #$08            ; Heroic full final HP!
@ho: sta pl_hp

    ldx #15
    lda #$00
@cd: sta dan_act,x
    dex
    bpl @cd
    ldx #$03
@cb: sta pb_act,x
    dex
    bpl @cb

    lda #SONG_SPEEDMETAL
    jsr call_audio_play_song
    jmp ppu_on

b9_pals:
    .byte $0F,$04,$15,$30,  $0F,$05,$16,$27,  $0F,$0C,$2C,$30,  $0F,$00,$10,$30
    .byte $0F,$01,$21,$30,  $0F,$04,$24,$30,  $0F,$05,$16,$27,  $0F,$0C,$27,$30

b9_hud1: .byte "KAEL:       ZORATH-IX:        ", 0
b9_hud2: .byte "PH:1 INVERT 2 CONDUITS->CORE! ", 0

b9_vx: .byte $02, $01, $00, $FF, $FE, $FF, $00, $01
b9_vy: .byte $02, $02, $03, $02, $02, $02, $02, $02

b9_tick:
    lda pl_invuln
    beq @ni
    dec pl_invuln
@ni:
    lda pl_shoot_cd
    beq @nc
    dec pl_shoot_cd
@nc:
    lda boss_hit_fl
    beq @nh
    dec boss_hit_fl
@nh:
    lda boss_state
    cmp #$03
    bne @alive
    ; 96-frame Cosmic Supernova Death -> GRAND ENDING MANGA SPREAD!
    dec boss_tmr
    bne @dd
    jmp boss_finish_victory
@dd:
    lda boss_tmr
    and #$07
    bne @dr
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
@dr: jmp b9_draw_sprites

@alive:
    ; 1. Kael Run & Jump across Floating Cosmic Platforms!
    lda pad1
    and #BTN_LEFT
    beq @mr
    lda pl_x_lo
    cmp #16
    bcc @jc
    sec
    sbc #$02
    sta pl_x_lo
    lda #$01
    sta pl_dir
    jmp @jc
@mr: lda pad1
    and #BTN_RIGHT
    beq @jc
    lda pl_x_lo
    cmp #228
    bcs @jc
    clc
    adc #$02
    sta pl_x_lo
    lda #$00
    sta pl_dir

@jc:
    lda pl_ground
    beq @air
    lda pad1_new
    and #BTN_A
    beq @sc
    lda #$00
    sta pl_ground
    lda #$FB
    sta pl_vy_hi
    lda #SFX_MOVE
    jsr call_audio_play_sfx
    jmp @sc
@air:
    lda pl_y
    clc
    adc pl_vy_hi
    sta pl_y
    lda frame_lo
    and #$01
    bne @cf
    inc pl_vy_hi
@cf:
    lda pl_vy_hi
    bmi @sc
    ; Floating platforms at y=104 (cols 4..11 = x 32..95, cols 20..27 = x 160..223)
    lda pl_y
    cmp #102
    bcc @chk_fl
    cmp #110
    bcs @chk_fl
    lda pl_x_lo
    cmp #24
    bcc @chk_fl
    cmp #96
    bcc @land_mid
    cmp #152
    bcc @chk_fl
    cmp #224
    bcs @chk_fl
@land_mid:
    lda #104
    sta pl_y
    lda #$00
    sta pl_vy_hi
    lda #$01
    sta pl_ground
    jmp @sc
@chk_fl:
    lda pl_y
    cmp #184
    bcc @sc
    lda #184
    sta pl_y
    lda #$00
    sta pl_vy_hi
    lda #$01
    sta pl_ground

    ; 2. Kael Fire Upward Cosmic Focus Shots (B)
@sc:
    lda pad1_new
    and #BTN_B
    beq @zai
    lda pl_shoot_cd
    bne @zai
    lda #$08
    sta pl_shoot_cd
    ldx #$00
@fb: lda pb_act,x
    beq @sb
    inx
    cpx #$04
    bne @fb
    jmp @zai
@sb:
    lda #$01
    sta pb_act,x
    lda pl_x_lo
    clc
    adc #$04
    sta pb_x_lo,x
    lda pl_y
    sta pb_y,x
    lda #SFX_SHOT
    jsr call_audio_play_sfx

    ; 3. ZORATH-IX 4-PHASE COSMIC AI!
@zai:
    ; Drift menacingly across top nexus
    lda b_var1
    bne @zl
    inc b_var0
    lda b_var0
    cmp #184
    bcc @z_atk
    lda #$01
    sta b_var1
    jmp @z_atk
@zl:
    dec b_var0
    lda b_var0
    cmp #56
    bcs @z_atk
    lda #$00
    sta b_var1

@z_atk:
    ; Phase 4 (boss_phase == 3): AEGIS STRIDER SKYLIGHT RESCUE! Fires cyan support beam every 55 frames!
    lda boss_phase
    cmp #$03
    bne @z_emit
    inc b_var5
    lda b_var5
    cmp #55
    bcc @z_emit
    lda #$00
    sta b_var5
    ; Aegis blasts Zorath-IX for -2 support damage + chime!
    lda #$02
    jsr b9_damage_boss
    lda #SFX_COMPASS
    jsr call_audio_play_sfx

@z_emit:
    inc b_var2
    lda #26
    sec
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    cmp b_var2
    bcs @upd_bul
    lda #$00
    sta b_var2
    ; Emit Reality Shards (Ph2) or Cosmic Spirals (Ph1/3/4)!
    ldx #$00
@fd: lda dan_act,x
    beq @sd
    inx
    cpx #12
    bne @fd
    jmp @upd_bul
@sd:
    lda #$01
    sta dan_act,x
    lda boss_phase
    cmp #$01            ; Phase 2: Reality Prism Shards raining from sky!
    bne @sp_dan
    lda rng_lo
    and #$7F
    clc
    adc #48
    sta dan_x,x
    lda #48
    sta dan_y,x
    lda #$00
    sta dan_dx,x
    lda #$03
    sta dan_dy,x
    jmp @upd_bul
@sp_dan:
    lda b_var0
    clc
    adc #$08
    sta dan_x,x
    lda #72
    sta dan_y,x
    lda b_var4
    and #$07
    tay
    lda b9_vx,y
    sta dan_dx,x
    lda b9_vy,y
    sta dan_dy,x
    inc b_var4

    ; 4. Update Kael's Upward Shots vs Conduits (Ph1) & Zorath-IX Core!
@upd_bul:
    ldx #$00
@bl: lda pb_act,x
    bne @b9_on
    jmp @bn
@b9_on:
    lda pb_y,x
    sec
    sbc #$05
    sta pb_y,x
    cmp #44
    bcs @b9_in
    jmp @bk
@b9_in:

    ; Phase 1: Shooting Left Conduit (x=48, y=72) or Right Conduit (x=192, y=72) inverts them!
    lda boss_phase
    bne @chk_core
    lda pb_y,x
    cmp #84
    bcc @b9_c1
    jmp @bn
@b9_c1:
    lda pb_x_lo,x
    sec
    sbc #48
    clc
    adc #12
    cmp #26
    bcs @chk_rc
    lda b_var3
    ora #$01            ; Left Conduit INVERTED!
    sta b_var3
    lda #$00
    sta pb_act,x
    txa
    pha
    lda #SFX_COMPASS
    jsr call_audio_play_sfx
    pla
    tax
    jmp @bn
@chk_rc:
    lda pb_x_lo,x
    sec
    sbc #192
    clc
    adc #12
    cmp #26
    bcs @chk_core
    lda b_var3
    ora #$02            ; Right Conduit INVERTED!
    sta b_var3
    lda #$00
    sta pb_act,x
    txa
    pha
    lda #SFX_COMPASS
    jsr call_audio_play_sfx
    pla
    tax
    jmp @bn

@chk_core:
    lda pb_y,x
    cmp #80
    bcs @bn
    lda pb_x_lo,x
    sec
    sbc b_var0
    clc
    adc #$08
    cmp #32
    bcs @bn
    ; Hit Zorath-IX Core! (In Ph1, deals 4 dmg if conduits inverted, 1 chip otherwise!)
    lda #$00
    sta pb_act,x
    lda #$03
    ldy boss_phase
    bne @do_zd
    lda b_var3
    cmp #$03
    beq @do_zd4
    lda #$01            ; shielded chip until conduits inverted
    jmp @do_zd
@do_zd4:
    lda #$04
@do_zd:
    sta tmp4
    txa
    pha
    lda tmp4
    jsr b9_damage_boss
    pla
    tax
    jmp @bn
@bk: lda #$00
    sta pb_act,x
@bn: inx
    cpx #$04
    beq @b9_bdone
    jmp @bl
@b9_bdone:

    ; 5. Update Cosmic Projectiles / Shards
    ldx #$00
@dl: lda dan_act,x
    beq @dn
    lda dan_x,x
    clc
    adc dan_dx,x
    sta dan_x,x
    cmp #$08
    bcc @dk
    cmp #248
    bcs @dk
    lda dan_y,x
    clc
    adc dan_dy,x
    sta dan_y,x
    cmp #202
    bcs @dk
    lda pl_x_lo
    clc
    adc #$06
    sec
    sbc dan_x,x
    bpl @dxp
    eor #$FF
    clc
    adc #$01
@dxp: cmp #$06
    bcs @dn
    lda pl_y
    clc
    adc #$06
    sec
    sbc dan_y,x
    bpl @dyp
    eor #$FF
    clc
    adc #$01
@dyp: cmp #$06
    bcs @dn
    lda #$00
    sta dan_act,x
    lda pl_invuln
    bne @dn
    lda #45
    sta pl_invuln
    lda #$01
    sta hud_dirty
    dec pl_hp
    bne @pok
    jmp boss_finish_defeat
@pok:
    txa
    pha
    lda #SFX_DASH
    jsr call_audio_play_sfx
    pla
    tax
    jmp @dn
@dk: lda #$00
    sta dan_act,x
@dn: inx
    cpx #12
    bne @dl

    jsr b9_update_hud
    jmp b9_draw_sprites

b9_damage_boss:
    sta tmp0
    lda #$08
    sta boss_hit_fl
    lda #$01
    sta hud_dirty
    lda boss_hp
    sec
    sbc tmp0
    bcs @ok
    lda #$00
@ok:
    sta boss_hp
    beq @die
    cmp #17
    bcc @p3
    cmp #33
    bcc @p2
    cmp #49
    bcc @p1
    lda #$00
    jmp @sp
@p1: lda #$01
    jmp @sp
@p2: lda #$02
    jmp @sp
@p3: lda #$03           ; PHASE 4 -> AEGIS STRIDER SKYLIGHT RESCUE!
@sp: sta boss_phase
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@die:
    lda #$03
    sta boss_state
    lda #96
    sta boss_tmr
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

b9_update_hud:
    lda hud_dirty
    bne @go
    rts
@go:
    lda #$00
    sta hud_dirty
    ldx #$00
@kp: txa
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

    lda boss_hp
    clc
    adc #$07
    lsr a
    lsr a
    lsr a
    sta ptr1
    ldx #$00
@bp: txa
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

    lda boss_phase
    clc
    adc #'1'
    ldx #$20
    ldy #$44
    jmp vram_queue_byte

b9_draw_sprites:
    ; 1. Kael
    lda pl_invuln
    and #$04
    bne @sk
    lda pl_x_lo
    sta tmp0
    lda pl_y
    sta tmp1
    lda #$00
    sta tmp2
    lda #$00
    ldy pl_dir
    beq @kp
    ora #$40
@kp: sta tmp3
    jsr oam_push_16x16
@sk:
    ; 2. Colossal ZORATH-IX Central Cosmic Sovereign Core + Twin Wing Eyes!
    lda b_var0
    sta tmp0
    lda #52
    sta tmp1
    lda #$0C
    sta tmp2
    lda #$02
    ldy boss_hit_fl
    beq @zp
    lda #$03
@zp: sta tmp3
    jsr oam_push_16x16
    ; Twin Flanking Cosmic Wings
    lda b_var0
    sec
    sbc #22
    sta tmp0
    lda #56
    sta tmp1
    lda #$10
    sta tmp2
    lda #$01
    sta tmp3
    jsr oam_push_16x16
    lda b_var0
    clc
    adc #22
    sta tmp0
    lda #56
    sta tmp1
    lda #$10
    sta tmp2
    lda #$41
    sta tmp3
    jsr oam_push_16x16

    ; Phase 1: Left & Right Null-Conduit Nodes (Crimson -> Gold when inverted!)
    lda boss_phase
    bne @chk_aegis
    lda #48
    sta tmp0
    lda #68
    sta tmp1
    lda #$22
    sta tmp2
    lda #$02
    ldy b_var3
    tya
    and #$01
    beq @lc_p
    lda #$03
    jmp @lc_d
@lc_p: lda #$02
@lc_d: sta tmp3
    jsr oam_push
    lda #192
    sta tmp0
    lda #68
    sta tmp1
    lda #$22
    sta tmp2
    lda b_var3
    and #$02
    beq @rc_p
    lda #$03
    jmp @rc_d
@rc_p: lda #$02
@rc_d: sta tmp3
    jsr oam_push
    jmp @dr_pb

@chk_aegis:
    ; PHASE 4 CLIMAX: MK-IV AEGIS STRIDER DROPS THROUGH SKYLIGHT TO ASSIST KAEL!!
    lda boss_phase
    cmp #$03
    bne @dr_pb
    lda #24
    sta tmp0
    lda #76
    sta tmp1
    lda #$18            ; Heroic Aegis Strider Skylight Rescue Mech!
    sta tmp2
    lda #$00
    sta tmp3
    jsr oam_push_16x16

@dr_pb:
    ldx #$00
@bl: lda pb_act,x
    beq @bn
    lda pb_x_lo,x
    sta tmp0
    lda pb_y,x
    sta tmp1
    lda #$2D
    sta tmp2
    lda #$03
    sta tmp3
    txa
    pha
    jsr oam_push
    pla
    tax
@bn: inx
    cpx #$04
    beq @b9_bdone
    jmp @bl
@b9_bdone:

    ldx #$00
@dl: lda dan_act,x
    beq @dn
    lda dan_x,x
    sta tmp0
    lda dan_y,x
    sta tmp1
    lda #$1C
    ldy boss_phase
    cpy #$01
    bne @dt
    lda #$20            ; Reality Prism Shard!
@dt: sta tmp2
    lda #$02
    sta tmp3
    txa
    pha
    jsr oam_push
    pla
    tax
@dn: inx
    cpx #12
    bne @dl
    rts
