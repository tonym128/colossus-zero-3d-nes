; =====================================================================
; COLOSSUS ZERO — BOSS 8: ARCHON KRAAL (BANK15 @ $8000)
; Speeding Armored Train Combined Arms -> Phase 3 Unchained Exo-Suit Duel!
; Soundtrack: Speed-Metal / Arena Hard Rock!
; =====================================================================

.segment "BANK15"

B8_MAX_HP = 48
; Phase 0 (48..33): Dreadnought Arm Siege (Gatling sweeps + timed shield openings)
; Phase 1 (32..17): Stolen Pillar Modes (Dropping Steel Crates + Spread Danmaku!)
; Phase 2 (16..1):  UNCHAINED WARLORD! Kraal leaps onto the train roof in his Exo-Suit ($14..$17)!

b8_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr

    ldy #$00
@pl: lda b8_pals,y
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
    lda #<b8_hud1
    sta ptr0
    lda #>b8_hud1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #<b8_hud2
    sta ptr0
    lda #>b8_hud2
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

    ; Upper Gantry Platform (row 16, cols 4..18)
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$04
    sta PPUADDR
    lda #$61
    ldx #15
@gp: sta PPUDATA
    dex
    bne @gp

    ; Speeding Armored Train Car Roof (row 24 = $2300) + Spinning Wheels (row 25 = $2320)!
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$00
    sta PPUADDR
    lda #$7C            ; Armored Train Car
    ldx #32
@tc: sta PPUDATA
    dex
    bne @tc
    lda #$7D            ; Train Wheels & Rails!
    ldx #32
@tw: sta PPUDATA
    dex
    bne @tw

    lda #B8_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    sta b_var1          ; kraal dir
    sta b_var2          ; fire timer
    sta b_var3          ; shield toggle timer
    sta b_var4          ; kraal vy (Phase 3 leaps!)
    sta pl_invuln
    sta pl_vy_hi
    sta pl_shoot_cd
    sta scroll_x
    sta scroll_y
    lda #48
    sta pl_x_lo
    lda #176
    sta pl_y
    lda #196
    sta b_var0          ; Kraal X
    lda #112
    sta b_var5          ; Kraal Y
    lda #$01
    sta pl_ground
    sta hud_dirty
    lda max_pilot_hp
    bne @ho
    lda #$06
@ho: sta pl_hp

    ldx #$05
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

b8_pals:
    .byte $0F,$00,$10,$30,  $0F,$06,$16,$27,  $0F,$0C,$2C,$30,  $0F,$05,$15,$30
    .byte $0F,$01,$21,$30,  $0F,$06,$16,$27,  $0F,$05,$16,$30,  $0F,$0C,$27,$30

b8_hud1: .byte "KAEL:       ARCHON KRAAL:     ", 0
b8_hud2: .byte "PH:1 BREAK DREADNOUGHT ARMS!  ", 0

b8_tick:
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
    dec boss_tmr
    bne @dd
    jmp boss_finish_victory
@dd:
    lda boss_tmr
    and #$07
    bne @dr
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
@dr: jmp b8_draw_sprites

@alive:
    ; 1. Kael Run & Jump across Train Roof (y=176) & Upper Gantry (y=112)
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
    lda pl_y
    cmp #110
    bcc @cb_fl
    cmp #118
    bcs @cb_fl
    lda pl_x_lo
    cmp #28
    bcc @cb_fl
    cmp #148
    bcs @cb_fl
    lda #112
    sta pl_y
    lda #$00
    sta pl_vy_hi
    lda #$01
    sta pl_ground
    jmp @sc
@cb_fl:
    lda pl_y
    cmp #176
    bcc @sc
    lda #176
    sta pl_y
    lda #$00
    sta pl_vy_hi
    lda #$01
    sta pl_ground

    ; 2. Kael Fire Pulse Carbine
@sc:
    lda pad1_new
    and #BTN_B
    beq @kai
    lda pl_shoot_cd
    bne @kai
    lda #$09
    sta pl_shoot_cd
    ldx #$00
@fb: lda pb_act,x
    beq @sb
    inx
    cpx #$04
    bne @fb
    jmp @kai
@sb:
    lda #$01
    sta pb_act,x
    lda pl_x_lo
    clc
    adc #$04
    sta pb_x_lo,x
    lda pl_y
    clc
    adc #$04
    sta pb_y,x
    lda pl_dir
    bne @sl
    lda #$05
    sta pb_dx,x
    jmp @ss
@sl: lda #$FB
    sta pb_dx,x
@ss: lda #SFX_SHOT
    jsr call_audio_play_sfx

    ; 3. ARCHON KRAAL 3-Phase AI!
@kai:
    lda boss_phase
    cmp #$02
    beq @p3_duel

    ; Phase 0 & 1: Dreadnought hovers & sweeps on right rail while firing Gatling / Crates!
    lda frame_lo
    and #$20
    beq @k_up
    lda b_var5
    cmp #156
    bcs @k_fire
    inc b_var5
    jmp @k_fire
@k_up:
    lda b_var5
    cmp #96
    bcc @k_fire
    dec b_var5
    jmp @k_fire

@p3_duel:
    ; PHASE 3: UNCHAINED WARLORD DUEL! Kraal leaps & dashes across the train roof at y=176!
    lda #176
    sta b_var5
    lda b_var1
    bne @kr_r
    lda b_var0
    sec
    sbc #$02
    sta b_var0
    cmp #36
    bcs @k_fire
    lda #$01
    sta b_var1
    jmp @k_fire
@kr_r:
    lda b_var0
    clc
    adc #$02
    sta b_var0
    cmp #212
    bcc @k_fire
    lda #$00
    sta b_var1

@k_fire:
    inc b_var2
    lda #34
    sec
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    cmp b_var2
    bcs @upd_bul
    lda #$00
    sta b_var2
    ldx #$00
@fh: lda dan_act,x
    beq @sh
    inx
    cpx #$06
    bne @fh
    jmp @upd_bul
@sh:
    lda #$01
    sta dan_act,x
    lda b_var0
    sta dan_x,x
    lda b_var5
    clc
    adc #$04
    sta dan_y,x
    lda #$FD            ; shoot toward player
    ldy pl_x_lo
    cpy b_var0
    bcc @sdx
    lda #$03
@sdx: sta dan_dx,x
    lda #$00
    ldy boss_phase
    cpy #$01            ; Phase 2 drops arcing steel crates too!
    bne @sdy
    lda rng_lo
    and #$01
    beq @sdy
    lda pl_x_lo
    sta dan_x,x
    lda #48
    sta dan_y,x
    lda #$00
    sta dan_dx,x
    lda #$02
@sdy: sta dan_dy,x

    ; 4. Update Player Bullets vs Kraal
@upd_bul:
    ldx #$00
@bl: lda pb_act,x
    beq @bn
    lda pb_x_lo,x
    clc
    adc pb_dx,x
    sta pb_x_lo,x
    cmp #$0C
    bcc @bk
    cmp #244
    bcs @bk
    lda pb_x_lo,x
    sec
    sbc b_var0
    clc
    adc #$08
    cmp #26
    bcs @bn
    lda pb_y,x
    sec
    sbc b_var5
    clc
    adc #$08
    cmp #26
    bcs @bn
    lda #$00
    sta pb_act,x
    txa
    pha
    lda #$02
    jsr b8_damage_boss
    pla
    tax
    jmp @bn
@bk: lda #$00
    sta pb_act,x
@bn: inx
    cpx #$04
    bne @bl

    ; 5. Update Kraal Projectiles
    ldx #$00
@hl: lda dan_act,x
    beq @hn
    lda dan_x,x
    clc
    adc dan_dx,x
    sta dan_x,x
    cmp #$08
    bcc @hk
    cmp #248
    bcs @hk
    lda dan_y,x
    clc
    adc dan_dy,x
    sta dan_y,x
    cmp #196
    bcs @hk
    lda pl_x_lo
    sec
    sbc dan_x,x
    clc
    adc #$08
    cmp #16
    bcs @hn
    lda pl_y
    sec
    sbc dan_y,x
    clc
    adc #$08
    cmp #16
    bcs @hn
    lda #$00
    sta dan_act,x
    lda pl_invuln
    bne @hn
    lda #40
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
    jmp @hn
@hk: lda #$00
    sta dan_act,x
@hn: inx
    cpx #$06
    bne @hl

    jsr b8_update_hud
    jmp b8_draw_sprites

b8_damage_boss:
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
    bcc @p2
    cmp #33
    bcc @p1
    lda #$00
    jmp @sp
@p1: lda #$01
    jmp @sp
@p2: lda #$02
@sp: sta boss_phase
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@die:
    lda #$03
    sta boss_state
    lda #75
    sta boss_tmr
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

b8_update_hud:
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
    adc #$05
    ldy #$00
@d6: cmp #$06
    bcc @d6o
    sec
    sbc #$06
    iny
    jmp @d6
@d6o:
    sty ptr1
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
    adc #$39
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

b8_draw_sprites:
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
    ; 2. Archon Kraal (Dreadnought + Arms in Ph 1/2 -> Unchained Exo-Suit in Ph 3!)
    lda b_var0
    sta tmp0
    lda b_var5
    sta tmp1
    lda #$14            ; Archon Kraal Exo-Suit / Dreadnought Core!
    sta tmp2
    lda #$01
    ldy boss_hit_fl
    beq @ap
    lda #$02
@ap: sta tmp3
    jsr oam_push_16x16

    ; Dreadnought Armor Shoulders in Phase 0 & 1!
    lda boss_phase
    cmp #$02
    beq @dr_p
    lda b_var0
    clc
    adc #16
    sta tmp0
    lda b_var5
    sec
    sbc #$08
    sta tmp1
    lda #$0C
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push_16x16

@dr_p:
    ldx #$00
@bl: lda pb_act,x
    beq @bn
    lda pb_x_lo,x
    sta tmp0
    lda pb_y,x
    sta tmp1
    lda #$2C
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
    bne @bl

    ldx #$00
@hl: lda dan_act,x
    beq @hn
    lda dan_x,x
    sta tmp0
    lda dan_y,x
    sta tmp1
    lda #$1C
    sta tmp2
    lda #$02
    sta tmp3
    txa
    pha
    jsr oam_push
    pla
    tax
@hn: inx
    cpx #$06
    bne @hl
    rts
