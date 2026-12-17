; =====================================================================
; COLOSSUS ZERO — BOSS 6: SOLARIS SERAPH (BANK13 @ $8000)
; Bullet Hell (Danmaku Platformer + Graze-Counter!) — Trance-Rave
; 16 simultaneous Danmaku Bullets (Spirals, Fans, Mandalas)!
; Hold [A] for Focus Slow-Walk (4x4 core) & GRAZE bullets -> [B] Choir Counter!
; =====================================================================

.segment "BANK13"

B6_MAX_HP = 48
; ZP: b_var0 = graze_charge (0..20), b_var1 = spiral_angle (0..15), b_var2 = fire_tmr,
;     b_var3 = seraph_x, b_var4 = seraph_dir

b6_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr

    ldy #$00
@pl: lda b6_pals,y
    sta pal_buf,y
    iny
    cpy #32
    bne @pl

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$21
    sta PPUADDR
    lda #<b6_hud1
    sta ptr0
    lda #>b6_hud1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #<b6_hud2
    sta ptr0
    lda #>b6_hud2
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

    ; Starry Stratosphere + Ice Cathedral Balconies
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$40
    sta PPUADDR
    lda #$79            ; Cathedral Ice Balcony floor
    ldx #32
@fl: sta PPUDATA
    dex
    bne @fl

    lda #B6_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    sta b_var0          ; graze meter
    sta b_var1          ; angle
    sta b_var2          ; pattern timer
    sta b_var4
    sta pl_invuln
    sta pl_shoot_cd
    sta scroll_x
    sta scroll_y
    lda #120
    sta pl_x_lo
    sta b_var3          ; seraph_x
    lda #176
    sta pl_y
    lda max_pilot_hp
    bne @ho
    lda #$06
@ho: sta pl_hp
    lda #$01
    sta hud_dirty

    ldx #15
    lda #$00
@cd: sta dan_act,x
    dex
    bpl @cd
    ldx #$03
@cb: sta pb_act,x
    dex
    bpl @cb

    lda #SONG_TRANCE_RAVE
    jsr call_audio_play_song
    jmp ppu_on

b6_pals:
    .byte $0F,$01,$2C,$30,  $0F,$04,$24,$30,  $0F,$07,$27,$37,  $0F,$00,$10,$30
    .byte $0F,$01,$21,$30,  $0F,$04,$24,$30,  $0F,$06,$27,$30,  $0F,$0C,$2C,$30

b6_hud1: .byte "KAEL:       SOLARIS:          ", 0
b6_hud2: .byte "PH:1 HOLD A:FOCUS  B:CHOIR!   ", 0

; 8-direction Danmaku velocity table (dx, dy) for crisp spiral & fan curtains!
dan_vx_tbl: .byte $02, $02, $01, $00, $FF, $FE, $FE, $FF
dan_vy_tbl: .byte $01, $02, $02, $02, $02, $02, $01, $02

b6_tick:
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
@dr: jmp b6_draw_sprites

@alive:
    ; 1. 8-Way Danmaku Movement (Hold A = 1px Focus Slow-Walk, Normal = 2px!)
    lda #$02
    ldy pad1
    tya
    and #BTN_A
    beq @got_spd
    lda #$01            ; Razor-precise Focus Walk!
    jmp @set_sp
@got_spd:
    lda #$02
@set_sp:
    sta tmp4
    lda pad1
    and #BTN_LEFT
    beq @mr
    lda pl_x_lo
    sec
    sbc tmp4
    cmp #16
    bcc @mu
    sta pl_x_lo
    jmp @mu
@mr: lda pad1
    and #BTN_RIGHT
    beq @mu
    lda pl_x_lo
    clc
    adc tmp4
    cmp #226
    bcs @mu
    sta pl_x_lo
@mu: lda pad1
    and #BTN_UP
    beq @md
    lda pl_y
    sec
    sbc tmp4
    cmp #108
    bcc @chk_fire
    sta pl_y
    jmp @chk_fire
@md: lda pad1
    and #BTN_DOWN
    beq @chk_fire
    lda pl_y
    clc
    adc tmp4
    cmp #196
    bcs @chk_fire
    sta pl_y

    ; 2. B button: Fire upward shots (OR unleash CHOIR COUNTER-BEAM if Graze >= 12!)
@chk_fire:
    lda pad1
    and #BTN_B
    beq @seraph_ai
    lda pl_shoot_cd
    bne @seraph_ai
    lda b_var0
    cmp #12             ; Full Graze Choir Counter ready?!
    bcc @norm_shot
    ; CHOIR COUNTER-BEAM! Nukes Solaris for -8 HP AND cancels all bullets on screen!!
    lda #$00
    sta b_var0
    ldx #15
@cb_clr: sta dan_act,x
    dex
    bpl @cb_clr
    lda #14
    sta pl_shoot_cd
    lda #$08
    jsr b6_damage_boss
    lda #SFX_COMPASS
    jsr call_audio_play_sfx
    jmp @seraph_ai

@norm_shot:
    lda #$08
    sta pl_shoot_cd
    ldx #$00
@fb: lda pb_act,x
    beq @sb
    inx
    cpx #$04
    bne @fb
    jmp @seraph_ai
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

    ; 3. SOLARIS SERAPH Movement & 3-Phase Danmaku Curtain Emitter!
@seraph_ai:
    lda b_var4
    bne @sr_l
    inc b_var3
    lda b_var3
    cmp #196
    bcc @emit_dan
    lda #$01
    sta b_var4
    jmp @emit_dan
@sr_l:
    dec b_var3
    lda b_var3
    cmp #44
    bcs @emit_dan
    lda #$00
    sta b_var4

@emit_dan:
    inc b_var2
    lda #18
    sec
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    cmp b_var2
    bcs @upd_bul
    lda #$00
    sta b_var2
    ; Emit 2-3 synchronized spiral/fan bullets!
    ldy #$02
    lda boss_phase
    beq @em_lp
    ldy #$03            ; Phase 2+: denser triple spiral!
@em_lp:
    sty tmp3
    ldx #$00
@fd: lda dan_act,x
    beq @sd
    inx
    cpx #16
    bne @fd
    jmp @upd_bul
@sd:
    lda #$01
    sta dan_act,x
    lda b_var3
    clc
    adc #$08
    sta dan_x,x
    lda #68
    sta dan_y,x
    lda b_var1
    and #$07
    tay
    lda dan_vx_tbl,y
    sta dan_dx,x
    lda dan_vy_tbl,y
    sta dan_dy,x
    inc b_var1
    ldy tmp3
    dey
    bne @em_lp

    ; 4. Update Kael's Upward Shots vs Solaris Seraph Core
@upd_bul:
    ldx #$00
@bl: lda pb_act,x
    beq @bn
    lda pb_y,x
    sec
    sbc #$05
    sta pb_y,x
    cmp #44
    bcc @bk
    cmp #78
    bcs @bn
    lda pb_x_lo,x
    sec
    sbc b_var3
    clc
    adc #$08
    cmp #30
    bcs @bn
    lda #$00
    sta pb_act,x
    txa
    pha
    lda #$02
    jsr b6_damage_boss
    pla
    tax
    jmp @bn
@bk: lda #$00
    sta pb_act,x
@bn: inx
    cpx #$04
    bne @bl

    ; 5. Update 16 Danmaku Bullets + 4x4 Core Hitbox + GRAZE Detector!
    ldx #$00
@dl: lda dan_act,x
    bne @dl_on
    jmp @dn
@dl_on:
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
    cmp #214
    bcs @dk

    ; Distance to Kael's center (pl_x + 6, pl_y + 6)
    lda pl_x_lo
    clc
    adc #$06
    sec
    sbc dan_x,x
    bpl @dxp
    eor #$FF
    clc
    adc #$01
@dxp: sta tmp0
    lda pl_y
    clc
    adc #$06
    sec
    sbc dan_y,x
    bpl @dyp
    eor #$FF
    clc
    adc #$01
@dyp: sta tmp1
    ; Tiny fair 4x4 danmaku hitbox!
    lda tmp0
    cmp #$05
    bcs @chk_graze
    lda tmp1
    cmp #$05
    bcs @chk_graze
    ; HIT KAEL!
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

@chk_graze:
    ; Within 14px without getting hit -> GRAZE SPARK (+1 Choir Counter)!
    lda tmp0
    cmp #14
    bcs @dn
    lda tmp1
    cmp #14
    bcs @dn
    lda b_var0
    cmp #16
    bcs @dn
    inc b_var0
    jmp @dn
@dk: lda #$00
    sta dan_act,x
@dn: inx
    cpx #16
    beq @d6_done
    jmp @dl
@d6_done:

    jsr b6_update_hud
    jmp b6_draw_sprites

b6_damage_boss:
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

b6_update_hud:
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
    adc #$35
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

b6_draw_sprites:
    ; 1. Kael + Glowing 4x4 Focus Graze Core Diamond!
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
    ldy b_var0
    cpy #12
    bcc @kn
    lda #$03            ; Choir Counter Ready glow!
@kn: sta tmp3
    jsr oam_push_16x16
    ; Show 4x4 Focus Hitbox Diamond when holding A!
    lda pad1
    and #BTN_A
    beq @sk
    lda pl_x_lo
    clc
    adc #$04
    sta tmp0
    lda pl_y
    clc
    adc #$04
    sta tmp1
    lda #$1E
    sta tmp2
    lda #$03
    sta tmp3
    jsr oam_push
@sk:
    ; 2. Colossal SOLARIS SERAPH (Winged Core + Flanking Wing Generators!)
    lda b_var3
    sta tmp0
    lda #52
    sta tmp1
    lda #$0C
    sta tmp2
    lda #$01
    ldy boss_hit_fl
    beq @sp
    lda #$02
@sp: sta tmp3
    jsr oam_push_16x16
    ; Left & Right Mechanical Angel Wings!
    lda b_var3
    sec
    sbc #20
    sta tmp0
    lda #48
    sta tmp1
    lda #$10
    sta tmp2
    lda #$03
    sta tmp3
    jsr oam_push_16x16
    lda b_var3
    clc
    adc #20
    sta tmp0
    lda #48
    sta tmp1
    lda #$10
    sta tmp2
    lda #$43
    sta tmp3
    jsr oam_push_16x16

    ; 3. Player Shots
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

    ; 4. 16 High-Contrast Danmaku Star/Ring Bullets!
    ldx #$00
@dl: lda dan_act,x
    bne @dl_on
    jmp @dn
@dl_on:
    lda dan_x,x
    sta tmp0
    lda dan_y,x
    sta tmp1
    txa
    and #$01
    clc
    adc #$1C            ; alternating Star ($1C) & Ring ($1D) bullets!
    sta tmp2
    lda #$02
    sta tmp3
    txa
    pha
    jsr oam_push
    pla
    tax
@dn: inx
    cpx #16
    beq @d6_done
    jmp @dl
@d6_done:
    rts
