; =====================================================================
; COLOSSUS ZERO — BOSS 7: LEVIATHAN-07 (BANK14 @ $8000)
; 3-Stage Physical Transformation: Multi-Deck Breach -> Internal Boarding -> Heart Core!
; Soundtrack: Thrash Punk!
; =====================================================================

.segment "BANK14"

B7_MAX_HP = 36
; Phase 0 (36..25): OCEAN BREACH! Jump across salvage barges & shatter Dorsal Fin Locks!
; Phase 1 (24..13): INSIDE THE BELLY! Screen transforms into pulsing organic stomach walls — shatter Esophagus Turbines!
; Phase 2 (12..1):  BIO-REACTOR HEART! Dodge sweeping Sonar Waves & destroy the beating Heart-Core!

b7_init:
    lda #$00
    sta hud_split_en
    lda #B7_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    sta b_var0          ; boss target X
    sta b_var1          ; boss dir
    sta b_var2          ; hazard timer
    sta pl_invuln
    sta pl_vy_hi
    sta pl_shoot_cd
    sta scroll_x
    sta scroll_y
    lda #48
    sta pl_x_lo
    lda #168
    sta pl_y
    lda #180
    sta b_var0
    lda #$01
    sta pl_ground
    sta hud_dirty
    lda max_pilot_hp
    bne @ho
    lda #$06
@ho: sta pl_hp

    ldx #$03
    lda #$00
@cl: sta pb_act,x
    sta dan_act,x
    dex
    bpl @cl

    lda #SONG_SKATEPUNK
    jsr call_audio_play_song
    jmp b7_load_stage_visuals

; Transform the entire arena BG & Palette for each of Leviathan-07's 3 physical stages!
b7_load_stage_visuals:
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr

    ; Pick stage palette: Ph0=Deep Ocean Cyan, Ph1=Pulsing Crimson Stomach, Ph2=Glowing Reactor Core!
    lda boss_phase
    asl a
    asl a
    asl a
    asl a               ; * 16
    tax
    ldy #$00
@bp: lda b7_stage_pals,x
    sta pal_buf,y
    inx
    iny
    cpy #16
    bne @bp
    ldy #$00
@sp: lda b7_spr_pals,y
    sta pal_buf+16,y
    iny
    cpy #16
    bne @sp

    ; HUD Rows 1..3
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$21
    sta PPUADDR
    lda #<b7_hud1
    sta ptr0
    lda #>b7_hud1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    ldx boss_phase
    lda b7_h2_lo,x
    sta ptr0
    lda b7_h2_hi,x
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

    ; Stage-specific platform layout!
    lda boss_phase
    bne @st_internal
    ; Phase 0: Salvage Barge Decks (row 23) over churning Ocean Waves (rows 25..27)
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$E2
    sta PPUADDR
    lda #$7A            ; Ocean Barge Deck
    ldx #28
@bg: sta PPUDATA
    dex
    bne @bg
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$20
    sta PPUADDR
    lda #$6B            ; Ocean Waves
    ldx #64
@wv: sta PPUDATA
    dex
    bne @wv
    jmp @vis_done

@st_internal:
    ; Phase 1 & 2: INSIDE LEVIATHAN'S BELLY! Organic Rib-Ceiling (row 5) + Wrecked Sub Decks (row 16 & 23) + Acid!
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$A0
    sta PPUADDR
    lda #$7B            ; Organic Stomach Rib Ceiling!
    ldx #32
@rb: sta PPUDATA
    dex
    bne @rb
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$06
    sta PPUADDR
    lda #$61            ; Mid Floating Submarine Wreck Platform!
    ldx #20
@mp: sta PPUDATA
    dex
    bne @mp
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$E2
    sta PPUADDR
    lda #$7A
    ldx #28
@bf: sta PPUDATA
    dex
    bne @bf
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$20
    sta PPUADDR
    lda #$6B            ; Digestive Acid Tide!
    ldx #64
@ac: sta PPUDATA
    dex
    bne @ac

@vis_done:
    lda #$01
    sta hud_dirty
    jmp ppu_on

b7_stage_pals:
    ; Ph 0: Deep Ocean
    .byte $0F,$0C,$2C,$30,  $0F,$01,$11,$21,  $0F,$00,$10,$30,  $0F,$0C,$1C,$30
    ; Ph 1: Inside Stomach (Crimson Bio-Walls!)
    .byte $0F,$05,$16,$30,  $0F,$06,$16,$26,  $0F,$09,$2A,$30,  $0F,$05,$15,$30
    ; Ph 2: Bio-Reactor Heart Core!
    .byte $0F,$04,$24,$30,  $0F,$05,$16,$27,  $0F,$0C,$2C,$30,  $0F,$04,$14,$30
b7_spr_pals:
    .byte $0F,$01,$21,$30,  $0F,$0C,$2C,$30,  $0F,$06,$16,$30,  $0F,$07,$27,$37

b7_hud1: .byte "KAEL:       LEVIATHAN-07:     ", 0
b7_h2_lo: .byte <b7_h2a, <b7_h2b, <b7_h2c
b7_h2_hi: .byte >b7_h2a, >b7_h2b, >b7_h2c
b7_h2a:   .byte "PH:1 BREAK DORSAL FIN LOCKS!  ", 0
b7_h2b:   .byte "PH:2 INSIDE BELLY! HIT TURBINE", 0
b7_h2c:   .byte "PH:3 DESTROY BIO-REACTOR HEART", 0

b7_tick:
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
@dr: jmp b7_draw_sprites

@alive:
    ; 1. Kael Run, Jump (between lower deck y=168 & internal sub deck y=112!) & Shoot!
    lda pad1
    and #BTN_LEFT
    beq @mr
    lda pl_x_lo
    cmp #20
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
    cmp #224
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
    ; Check mid platform landing (y=112) in Phase 1 & 2 when falling!
    lda pl_vy_hi
    bmi @sc
    lda boss_phase
    beq @chk_bot
    lda pl_y
    cmp #110
    bcc @chk_bot
    cmp #118
    bcs @chk_bot
    lda pl_x_lo
    cmp #44
    bcc @chk_bot
    cmp #204
    bcs @chk_bot
    lda #112
    sta pl_y
    lda #$00
    sta pl_vy_hi
    lda #$01
    sta pl_ground
    jmp @sc
@chk_bot:
    lda pl_y
    cmp #168
    bcc @sc
    lda #168
    sta pl_y
    lda #$00
    sta pl_vy_hi
    lda #$01
    sta pl_ground

    ; 2. Shoot (Horizontal or UP!)
@sc:
    lda pad1_new
    and #BTN_B
    beq @ai
    lda pl_shoot_cd
    bne @ai
    lda #$09
    sta pl_shoot_cd
    ldx #$00
@fb: lda pb_act,x
    beq @sb
    inx
    cpx #$04
    bne @fb
    jmp @ai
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
    lda pad1
    and #BTN_UP
    beq @sh_h
    lda #$00
    sta pb_dx,x
    lda #$FC
    sta pb_dy,x
    jmp @ssfx
@sh_h:
    lda #$00
    sta pb_dy,x
    lda pl_dir
    bne @sh_l
    lda #$04
    sta pb_dx,x
    jmp @ssfx
@sh_l:
    lda #$FC
    sta pb_dx,x
@ssfx:
    lda #SFX_SHOT
    jsr call_audio_play_sfx

    ; 3. Leviathan-07 AI (Surging Dorsal Lock -> Stomach Turbine -> Thrashing Heart!)
@ai:
    lda b_var1
    bne @al
    inc b_var0
    lda b_var0
    cmp #200
    bcc @ahaz
    lda #$01
    sta b_var1
    jmp @ahaz
@al:
    dec b_var0
    lda b_var0
    cmp #48
    bcs @ahaz
    lda #$00
    sta b_var1

@ahaz:
    ; Spawn Geysers (Ph0) / Antibody Drones (Ph1) / Sonar Shockwaves (Ph2)!
    inc b_var2
    lda #44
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
    cpx #$04
    bne @fh
    jmp @upd_bul
@sh:
    lda #$01
    sta dan_act,x
    lda b_var0
    sta dan_x,x
    lda #100
    sta dan_y,x
    lda #$FE
    ldy pl_x_lo
    cpy b_var0
    bcc @s_dx
    lda #$02
@s_dx:
    sta dan_dx,x
    lda #$02
    sta dan_dy,x

    ; 4. Update Bullets vs Leviathan Core
@upd_bul:
    ldx #$00
@bl: lda pb_act,x
    beq @bn
    lda pb_x_lo,x
    clc
    adc pb_dx,x
    sta pb_x_lo,x
    cmp #12
    bcc @bk
    cmp #244
    bcs @bk
    lda pb_y,x
    clc
    adc pb_dy,x
    sta pb_y,x
    cmp #44
    bcc @bk

    ; Core target sits at (b_var0, 100 in Ph0/1, 88 in Ph2)
    lda pb_x_lo,x
    sec
    sbc b_var0
    clc
    adc #$08
    cmp #26
    bcs @bn
    lda pb_y,x
    sec
    sbc #88
    cmp #30
    bcs @bn
    lda #$00
    sta pb_act,x
    txa
    pha
    lda #$03
    jsr b7_damage_boss
    pla
    tax
    ; If Phase just changed (0->1 or 1->2), TRANSFORM THE ARENA STAGE!
    lda b_var7
    beq @bn
    lda #$00
    sta b_var7
    jmp b7_load_stage_visuals
@bk: lda #$00
    sta pb_act,x
@bn: inx
    cpx #$04
    bne @bl

    ; 5. Update Hazards
    ldx #$00
@hl: lda dan_act,x
    beq @hn
    lda dan_x,x
    clc
    adc dan_dx,x
    sta dan_x,x
    cmp #12
    bcc @hk
    cmp #244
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
    cmp #18
    bcs @hn
    lda pl_y
    sec
    sbc dan_y,x
    clc
    adc #$08
    cmp #18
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
    cpx #$04
    bne @hl

    jsr b7_update_hud
    jmp b7_draw_sprites

b7_damage_boss:
    sta tmp0
    lda #10
    sta boss_hit_fl
    lda #$01
    sta hud_dirty
    lda boss_phase
    sta tmp3            ; remember old phase
    lda boss_hp
    sec
    sbc tmp0
    bcs @ok
    lda #$00
@ok:
    sta boss_hp
    beq @die
    cmp #13
    bcc @p2
    cmp #25
    bcc @p1
    lda #$00
    jmp @sp
@p1: lda #$01
    jmp @sp
@p2: lda #$02
@sp: sta boss_phase
    cmp tmp3
    beq @no_tr
    lda #$01
    sta b_var7          ; trigger physical stage transformation!
@no_tr:
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@die:
    lda #$03
    sta boss_state
    lda #75
    sta boss_tmr
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

b7_update_hud:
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
    adc #$04
    ldy #$00
@d5: cmp #$05
    bcc @d5o
    sec
    sbc #$05
    iny
    jmp @d5
@d5o:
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
    rts

b7_draw_sprites:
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
    ; 2. Leviathan Target (Dorsal Fin Lock / Esophagus Turbine / Bio-Reactor Heart!)
    lda b_var0
    sta tmp0
    lda #92
    sta tmp1
    lda #$0C
    sta tmp2
    lda #$03
    ldy boss_hit_fl
    beq @lp
    lda #$02
@lp: sta tmp3
    jsr oam_push_16x16
    ; Flanking Spine/Rib Armor plates
    lda b_var0
    sec
    sbc #18
    sta tmp0
    lda #98
    sta tmp1
    lda #$10
    sta tmp2
    lda #$01
    sta tmp3
    jsr oam_push_16x16
    lda b_var0
    clc
    adc #18
    sta tmp0
    lda #98
    sta tmp1
    lda #$10
    sta tmp2
    lda #$41
    sta tmp3
    jsr oam_push_16x16

    ; 3. Player Shots & Boss Hazards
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
    lda #$1D
    sta tmp2
    lda #$02
    sta tmp3
    txa
    pha
    jsr oam_push
    pla
    tax
@hn: inx
    cpx #$04
    bne @hl
    rts
