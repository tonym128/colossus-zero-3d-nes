; =====================================================================
; COLOSSUS ZERO — BOSS 5: VEX-OSIRIS (BANK12 @ $8000)
; Precision Shooting & Mirror Ricochet Sniping! — Desert Prog-Rock
; Toggle 45-degree Prism Mirrors [A] & bank Laser Shots [B] around
; Phase-Glass Shields into Dilated Optical Shutters during tight windows!
; =====================================================================

.segment "BANK12"

B5_MAX_HP = 36
; 3 Prism Pylons at x = 64, 128, 192 (y = 136); angle in arena_grid[0..2] (0='/' $75, 1='\' $76)
; 3 Optical Eyes at x = 64, 128, 192 (y = 64); b_var0 = active open eye (0..2), b_var1 = shutter timer
; Kael runs on glass dune floor (y = 184) & jumps!

b5_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr

    ldy #$00
@pl: lda b5_pals,y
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
    lda #<b5_hud1
    sta ptr0
    lda #>b5_hud1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #<b5_hud2
    sta ptr0
    lda #>b5_hud2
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

    ; Draw VEX-OSIRIS Crystalline Pharaoh Mask & Phase-Glass Shield Bar (rows 6..10)
    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$44            ; row 10, col 4 -> Phase-Glass Shield blocking straight vertical shots!
    sta PPUADDR
    lda #$6F
    ldx #24
@sh: sta PPUDATA
    dex
    bne @sh

    ; Glass Dune Floor (row 25 = $2320)
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$20
    sta PPUADDR
    lda #$61
    ldx #32
@fl: sta PPUDATA
    dex
    bne @fl

    ; Init 3 Prism Angles & draw them on row 17 ($2228, $2230, $2238)
    lda #$00
    sta arena_grid+0
    lda #$01
    sta arena_grid+1
    lda #$00
    sta arena_grid+2
    jsr b5_draw_prisms_direct

    lda #B5_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    sta b_var0          ; open eye = 0
    sta b_var2          ; lance timer
    sta pl_invuln
    sta pl_vy_hi
    sta pl_shoot_cd
    sta scroll_x
    sta scroll_y
    lda #90
    sta b_var1          ; shutter window timer
    lda #120
    sta pl_x_lo
    lda #184
    sta pl_y
    lda #$01
    sta pl_ground
    sta hud_dirty
    lda max_pilot_hp
    bne @ho
    lda #$06
@ho: sta pl_hp

    ldx #$03
    lda #$00
@cb: sta pb_act,x
    sta dan_act,x
    dex
    bpl @cb

    lda #SONG_PROG_ROCK
    jsr call_audio_play_song
    jmp ppu_on

b5_pals:
    .byte $0F,$07,$27,$37,  $0F,$01,$21,$30,  $0F,$0C,$2C,$30,  $0F,$00,$10,$30
    .byte $0F,$01,$21,$30,  $0F,$07,$27,$37,  $0F,$06,$16,$30,  $0F,$0C,$2C,$30

b5_hud1: .byte "KAEL:       VEX-OSIRIS:       ", 0
b5_hud2: .byte "PH:1 UP:PRISM B:BANK SNIPE!   ", 0

b5_prism_x: .byte 64, 128, 192
b5_prism_ppu_lo: .byte $28, $30, $38

b5_draw_prisms_direct:
    ldx #$00
@lp:
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda b5_prism_ppu_lo,x
    sta PPUADDR
    lda arena_grid,x
    beq @sl
    lda #$76            ; '\'
    jmp @wr
@sl: lda #$75           ; '/'
@wr: sta PPUDATA
    inx
    cpx #$03
    bne @lp
    rts

; ---------------------------------------------------------------------
; BOSS 5 FRAME TICK
; ---------------------------------------------------------------------
b5_tick:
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
@dr: jmp b5_draw_sprites

@alive:
    ; 1. Kael Run & Jump on Glass Dunes
    lda pad1
    and #BTN_LEFT
    beq @mr
    lda pl_x_lo
    cmp #20
    bcc @jmp_c
    sec
    sbc #$02
    sta pl_x_lo
    lda #$01
    sta pl_dir
    jmp @jmp_c
@mr: lda pad1
    and #BTN_RIGHT
    beq @jmp_c
    lda pl_x_lo
    cmp #224
    bcs @jmp_c
    clc
    adc #$02
    sta pl_x_lo
    lda #$00
    sta pl_dir

@jmp_c:
    lda pl_ground
    beq @in_air
    lda pad1_new
    and #BTN_A
    beq @act_c
    lda #$00
    sta pl_ground
    lda #$FC
    sta pl_vy_hi
    lda #SFX_MOVE
    jsr call_audio_play_sfx
    jmp @act_c
@in_air:
    lda pl_y
    clc
    adc pl_vy_hi
    sta pl_y
    lda frame_lo
    and #$01
    bne @chk_fl
    inc pl_vy_hi
@chk_fl:
    lda pl_y
    cmp #184
    bcc @act_c
    lda #184
    sta pl_y
    lda #$00
    sta pl_vy_hi
    lda #$01
    sta pl_ground

    ; 2. UP toggles nearest Prism Pylon angle ('/' <-> '\')!
@act_c:
    lda pad1_new
    and #BTN_UP
    beq @chk_fire
    ldx #$00
@fp:
    lda pl_x_lo
    sec
    sbc b5_prism_x,x
    clc
    adc #20
    cmp #40
    bcs @fpn
    lda arena_grid,x
    eor #$01
    sta arena_grid,x
    ; Queue updated prism tile via vram_buf!
    beq @q_sl
    lda #$76
    jmp @q_go
@q_sl: lda #$75
@q_go:
    ldy b5_prism_ppu_lo,x
    ldx #$22
    jsr vram_queue_byte
    lda #SFX_EJECT
    jsr call_audio_play_sfx
    jmp @chk_fire
@fpn:
    inx
    cpx #$03
    bne @fp

    ; 3. B fires Precision Upward Laser Shot (bounces 90° off Prisms to bypass shield & snipe Eyes!)
@chk_fire:
    lda pad1_new
    and #BTN_B
    beq @upd_bul
    lda pl_shoot_cd
    bne @upd_bul
    lda #12
    sta pl_shoot_cd
    ldx #$00
@fb: lda pb_act,x
    beq @sb
    inx
    cpx #$04
    bne @fb
    jmp @upd_bul
@sb:
    lda #$01            ; 1 = moving UP toward prisms/eyes!
    sta pb_act,x
    lda pl_x_lo
    clc
    adc #$04
    sta pb_x_lo,x
    lda pl_y
    sta pb_y,x
    lda #$00
    sta pb_dx,x
    lda #$FC            ; -4 upward
    sta pb_dy,x
    lda #SFX_SHOT
    jsr call_audio_play_sfx

    ; 4. Update Ricochet Laser Bullets!
@upd_bul:
    ldx #$00
@bl: lda pb_act,x
    bne @bl_on
    jmp @bn
@bl_on:
    lda pb_x_lo,x
    clc
    adc pb_dx,x
    sta pb_x_lo,x
    cmp #12
    bcc @bk_t
    cmp #244
    bcs @bk_t
    lda pb_y,x
    clc
    adc pb_dy,x
    sta pb_y,x
    cmp #44
    bcs @bl_in
@bk_t:
    jmp @bk
@bl_in:

    ; Check Prism Pylon Ricochet at y=132..144!
    lda pb_act,x
    cmp #$01            ; not bounced yet
    bne @chk_eye
    lda pb_y,x
    sec
    sbc #132
    cmp #14
    bcs @chk_eye
    ldy #$00
@plp:
    lda pb_x_lo,x
    sec
    sbc b5_prism_x,y
    clc
    adc #$08
    cmp #18
    bcs @pnx
    ; RICOCHET! Bank sharply toward the currently Open Optical Eye!
    lda #$02            ; 2 = CHARGED RICOCHET BEAM (pierces shield!)
    sta pb_act,x
    lda arena_grid,y
    beq @bank_r
    lda #$FD            ; -3 left-up diagonal!
    sta pb_dx,x
    jmp @b_sfx
@bank_r:
    lda #$03            ; +3 right-up diagonal!
    sta pb_dx,x
@b_sfx:
    lda #$FD            ; -3 upward!
    sta pb_dy,x
    txa
    pha
    lda #SFX_COMPASS
    jsr call_audio_play_sfx
    pla
    tax
    jmp @bn
@pnx:
    iny
    cpy #$03
    bne @plp

@chk_eye:
    ; Check hit against Open Optical Eye (x=b5_prism_x[b_var0], y=64)!
    lda pb_y,x
    sec
    sbc #56
    cmp #22
    bcs @bn
    ldy b_var0
    lda pb_x_lo,x
    sec
    sbc b5_prism_x,y
    clc
    adc #10
    cmp #26
    bcs @bn
    ; HIT THE OPEN OPTICAL EYE!! Ricochet bank-shot deals HUGE 6 dmg; straight shot deals 2 dmg!
    lda pb_act,x
    cmp #$02
    beq @crit_hit
    lda #$02
    jmp @do_ehit
@crit_hit:
    lda #$06            ; CRITICAL RICOCHET BULLSEYE!
@do_ehit:
    sta tmp4
    lda #$00
    sta pb_act,x
    txa
    pha
    lda tmp4
    jsr b5_damage_boss
    pla
    tax
    jmp @bn
@bk:
    lda #$00
    sta pb_act,x
@bn:
    inx
    cpx #$04
    beq @b5_bdone
    jmp @bl
@b5_bdone:

    ; 5. Optical Shutter Rotation & Solar Lance Attack!
    dec b_var1
    bne @lance
    lda #95
    sec
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    sta b_var1
    ; Open next Optical Eye (0 -> 1 -> 2 -> 0)
    inc b_var0
    lda b_var0
    cmp #$03
    bcc @lance
    lda #$00
    sta b_var0

@lance:
    inc b_var2
    lda #58
    sec
    sbc boss_phase
    sbc boss_phase
    cmp b_var2
    bcs @upd_lances
    lda #$00
    sta b_var2
    ; Fire Solar Lance down from active eye!
    ldx #$00
@fln: lda dan_act,x
    beq @sln
    inx
    cpx #$04
    bne @fln
    jmp @upd_lances
@sln:
    lda #$01
    sta dan_act,x
    ldy b_var0
    lda b5_prism_x,y
    sta dan_x,x
    lda #76
    sta dan_y,x
    lda #$03
    sta dan_dy,x

@upd_lances:
    ldx #$00
@ll: lda dan_act,x
    beq @ln
    lda dan_y,x
    clc
    adc dan_dy,x
    sta dan_y,x
    cmp #202
    bcs @lk
    ; Hit Kael?
    lda pl_x_lo
    sec
    sbc dan_x,x
    clc
    adc #$08
    cmp #18
    bcs @ln
    lda pl_y
    sec
    sbc dan_y,x
    clc
    adc #$08
    cmp #18
    bcs @ln
    lda #$00
    sta dan_act,x
    lda pl_invuln
    bne @ln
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
    jmp @ln
@lk: lda #$00
    sta dan_act,x
@ln: inx
    cpx #$04
    bne @ll

    jsr b5_update_hud
    jmp b5_draw_sprites

b5_damage_boss:
    sta tmp0
    lda #10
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
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@die:
    lda #$03
    sta boss_state
    lda #75
    sta boss_tmr
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

b5_update_hud:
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
    adc #$38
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

b5_draw_sprites:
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
    ; 2. Three VEX-OSIRIS Optical Shutters (open eye glows bright cyan-gold!)
    ldx #$00
@el:
    lda b5_prism_x,x
    sec
    sbc #$04
    sta tmp0
    lda #58
    sta tmp1
    lda #$0C
    sta tmp2
    lda #$01            ; closed/dim bronze
    cpx b_var0
    bne @ep
    lda #$03            ; OPEN OPTICAL SHUTTER!
@ep: ldy boss_hit_fl
    beq @ego
    lda #$02
@ego: sta tmp3
    txa
    pha
    jsr oam_push_16x16
    pla
    tax
    inx
    cpx #$03
    bne @el

    ; 3. Laser Shots
    ldx #$00
@bl: lda pb_act,x
    beq @bn
    lda pb_x_lo,x
    sta tmp0
    lda pb_y,x
    sta tmp1
    lda #$22            ; Prism Laser Node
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

    ; 4. Solar Lances
    ldx #$00
@ll: lda dan_act,x
    beq @ln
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
@ln: inx
    cpx #$04
    bne @ll
    rts
