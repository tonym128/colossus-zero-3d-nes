; =====================================================================
; COLOSSUS ZERO — BOSS 6: SOLARIS SERAPH (BANK13 @ $8000)
; Bullet Hell (Danmaku Platformer + Graze-Counter!) — Trance-Rave
; 16 simultaneous Danmaku Bullets (Spirals, Fans, Mandalas)!
; Art and tables come from tools/solaris_art.py.
; Hold [A] for Focus Slow-Walk (4x4 core) & GRAZE bullets -> [B] Choir Counter!
; =====================================================================

.segment "BANK13"
.include "gen/solaris_tables.inc"

B6_MAX_HP = 48
; ZP: b_var0 = graze_charge (0..20), b_var1 = spiral_angle (0..15), b_var2 = fire_tmr,
;     b_var3 = seraph_x, b_var4 = seraph_dir, b_var5 = choir beam timer,
;     b_var6 = graze charge shown on the HUD, b_var7 = sky (phase) shown
b6_beamx = arena_grid       ; where the beam was sung from
b6_beamy = arena_grid+1

b6_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr
    ldx #$02
@chr:
    lda ss_chr_bg,x
    sta MMC5_CHR_SP1,x
    sta MMC5_CHR_BG1,x
    dex
    bpl @chr
    lda #SS_CHR_SPR
    sta MMC5_CHR_SP5

    ldx #15
@pl:
    lda ss_pals,x
    sta pal_buf,x
    lda b6_spr_pals,x
    sta pal_buf+16,x
    dex
    bpl @pl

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
    ; The cathedral: 24 rows straight after the divider
    lda #<ss_nt
    sta ptr0
    lda #>ss_nt
    sta ptr0+1
    ldx #$03
    ldy #$00
@nt:
    lda (ptr0),y
    sta PPUDATA
    iny
    bne @nt
    inc ptr0+1
    dex
    bne @nt
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    ldx #$00
@at:
    lda ss_attr,x
    sta PPUDATA
    inx
    cpx #64
    bne @at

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
    sta b_var5
    sta b_var7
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
    lda #$FF
    sta b_var6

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

b6_spr_pals:
    .byte $0F,$01,$21,$30,  $0F,$07,$27,$30,  $0F,$06,$16,$38,  $0F,$0C,$2C,$30

; Sky per phase: cathedral ice + window glass (3 + 3 colours)
b6_sky:
    .byte $01,$11,$21, $01,$03,$14      ; midnight
    .byte $03,$13,$23, $04,$05,$15      ; dusk
    .byte $06,$16,$26, $07,$06,$17      ; the sun burns through
b6_sky_ix: .byte 0, 6, 12

b6_hud1: .byte "KAEL:         SOLARIS:        "
b6_hud2: .byte "CHOIR:                A:FOCUS "
b6_sing: .byte "    B:SING! "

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
    lda b_var5
    beq @nv
    dec b_var5
@nv:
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
@dr:
    jsr b6_update_hud
    jmp b6_draw_sprites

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
    lda #20
    sta b_var5
    lda pl_x_lo
    sta b6_beamx
    lda pl_y
    sta b6_beamy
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

; One job per frame, so vblank never overruns
b6_update_hud:
    lda vram_len
    beq @free
@r: rts
@free:
    lda boss_phase          ; the sky turns with her temper
    cmp b_var7
    beq @bars
    sta b_var7
    tax
    ldy b6_sky_ix,x
    ldx #$00
@sk:
    lda b6_sky,y
    sta pal_buf+1,x
    lda b6_sky+3,y
    sta pal_buf+5,x
    iny
    inx
    cpx #$03
    bne @sk
    lda #$01
    sta pal_dirty
    rts
@bars:
    lda hud_dirty
    beq @choir
    lda #$00
    sta hud_dirty
    ldx #29
@t1:
    lda b6_hud1,x
    sta vram_buf+3,x
    dex
    bpl @t1
    ldx #$00
@kp:
    lda #$0A
    cpx pl_hp
    bcs @kq
    lda #$09
@kq:
    sta vram_buf+8,x
    inx
    cpx max_pilot_hp
    bcs @kd
    cpx #$08
    bne @kp
@kd:
    lda boss_hp             ; pips of 6 HP
    sta tmp0
    ldx #$00
@bp:
    ldy #$0A
    lda tmp0
    beq @bq
    dey
    sec
    sbc #$06
    bcs @bk
    lda #$00
@bk:
    sta tmp0
@bq:
    tya
    sta vram_buf+25,x
    inx
    cpx #$08
    bne @bp
    lda #$21
    bne @send
@choir:
    lda b_var0
    cmp b_var6
    beq @r
    sta b_var6
    ldx #29
@t2:
    lda b6_hud2,x
    sta vram_buf+3,x
    dex
    bpl @t2
    ldx #$00
@cp:
    lda #$0A
    cpx b_var0
    bcs @cq
    lda #$09
@cq:
    sta vram_buf+9,x
    inx
    cpx #12
    bne @cp
    lda b_var0
    cmp #12
    bcc @c2
    ldx #11
@sg:
    lda b6_sing,x
    sta vram_buf+21,x
    dex
    bpl @sg
@c2:
    lda #$41
@send:
    sta vram_buf+1
    lda #$20
    sta vram_buf
    lda #30
    sta vram_buf+2
    lda #$00
    sta vram_buf+33
    lda #33
    sta vram_len
    rts

; =====================================================================
; DRAW: Kael, shots and bullets first, so nothing lethal ever drops out
; =====================================================================
b6_draw_sprites:
    lda pl_invuln
    and #$04
    bne @sk
    lda pl_x_lo
    sta tmp0
    lda pl_y
    sta tmp1
    lda #$00
    sta tmp2
    ldy b_var0
    cpy #12
    bcc @kn
    lda #$03                ; choir ready: Kael glows
@kn: sta tmp3
    ; The 4x4 core goes in front of him while focusing
    lda pad1
    and #BTN_A
    beq @kb
    lda tmp3
    pha
    lda pl_x_lo
    clc
    adc #$02
    sta tmp0
    lda pl_y
    clc
    adc #$02
    sta tmp1
    lda #SS_CORE
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push
    pla
    sta tmp3
    lda pl_x_lo
    sta tmp0
    lda pl_y
    sta tmp1
    lda #$00
    sta tmp2
@kb:
    jsr oam_push_16x16
@sk:
    ; Danmaku: stars and rings, twinkling
    ldx #15
@dl:
    lda dan_act,x
    beq @dn
    lda dan_x,x
    sec
    sbc #$04
    sta tmp0
    lda dan_y,x
    sec
    sbc #$04
    sta tmp1
    txa
    and #$01
    asl a
    sta tmp2
    lda frame_lo
    lsr a
    lsr a
    lsr a
    and #$01
    ora tmp2
    clc
    adc #SS_STAR
    sta tmp2
    lda #$02
    sta tmp3
    stx loop_i
    jsr oam_push
    ldx loop_i
@dn:
    dex
    bpl @dl

    ldx #$03
@bl:
    lda pb_act,x
    beq @bn
    lda pb_x_lo,x
    sta tmp0
    lda pb_y,x
    sta tmp1
    lda #SS_SHOT
    sta tmp2
    lda #$03
    sta tmp3
    stx loop_i
    jsr oam_push
    ldx loop_i
@bn:
    dex
    bpl @bl

    ; Choir counter: a pillar of song, and a burst on the seraph
    lda b_var5
    beq @seraph
    lda b6_beamy
    sec
    sbc #$08
    sta tmp1
@bm:
    lda b6_beamx
    sta tmp0
    lda #SS_BEAM
    sta tmp2
    lda #$03
    sta tmp3
    jsr oam_push
    lda tmp0
    clc
    adc #$08
    sta tmp0
    lda #$43
    sta tmp3
    jsr oam_push
    lda tmp1
    sec
    sbc #$08
    sta tmp1
    cmp #40
    bcs @bm
    lda b_var5
    lsr a
    lsr a
    ldx b_var3
    ldy #56
    jsr b6_boom

@seraph:
    lda boss_state
    cmp #$03
    bne @wings
    ; Falling apart: a blast every 8 frames, and she fades near the end
    lda boss_tmr
    lsr a
    lsr a
    lsr a
    tay
    lda b_var3
    clc
    adc b6_die_x,y
    tax
    lda b6_die_y,y
    tay
    lda boss_tmr
    lsr a
    and #$03
    jsr b6_boom
    lda boss_tmr
    cmp #24
    bcc @done
    and #$02
    beq @done
@wings:
    lda #SS_BODY0
    sta ptr1
    lda frame_lo
    and #$10
    beq @wf
    lda #SS_BODY1
    sta ptr1
@wf:
    lda #36
    sta tmp1
    lda #$05
    sta tmp5
@row:
    ldx #$05
@col:
    stx loop_i
    lda b_var3
    clc
    adc b6_col_x,x
    sta tmp0
    lda ptr1
    clc
    adc b6_col_t,x
    sta tmp2
    lda b6_col_a,x
    ldy boss_hit_fl
    beq @cs
    and #$40
    ora #$02
@cs:
    sta tmp3
    jsr oam_push
    ldx loop_i
    dex
    bpl @col
    lda ptr1
    clc
    adc #$03
    sta ptr1
    lda tmp1
    clc
    adc #$08
    sta tmp1
    dec tmp5
    bne @row
@done:
    rts

; 48 px wide, centred on seraph_x + 8 (where she fires from and is hit)
b6_col_x: .byte <-16, <-8, 0, 8, 16, 24
b6_col_t: .byte 0, 1, 2, 2, 1, 0
b6_col_a: .byte $03, $03, $01, $41, $43, $43
b6_die_x: .byte 0, 14, <-12, 8, <-4, 18, <-16, 4, 12, <-8
b6_die_y: .byte 48, 60, 42, 64, 52, 44, 58, 50, 40, 62

; 16x16 blast, frame A (0 = last), top left (X, Y)
b6_boom:
    and #$03
    eor #$03
    clc
    adc #SS_BOOM
    sta tmp2
    stx tmp0
    sty tmp1
    lda #$01
    jsr @one
    lda tmp0
    clc
    adc #$08
    sta tmp0
    lda #$41
    jsr @one
    lda tmp1
    clc
    adc #$08
    sta tmp1
    lda #$C1
    jsr @one
    lda tmp0
    sec
    sbc #$08
    sta tmp0
    lda #$81
@one:
    sta tmp3
    jmp oam_push
