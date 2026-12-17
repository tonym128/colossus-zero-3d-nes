; =====================================================================
; COLOSSUS ZERO — BOSS 3: MONOLITH-K (BANK10 @ $8000)
; Interactive Tetris-Combat Boss! — Hyper-Techno Rave
; Align falling Tetrominoes in a 10x16 volcanic crucible well!
; Complete FULL HORIZONTAL ROWS -> SEISMIC LINE-CLEARS shatter the Golem!
; =====================================================================

.segment "BANK10"

B3_MAX_HP = 36
; Well is 10 cols (cols 11..20 -> pixel X = 88..167) x 16 rows (rows 10..25 -> pixel Y = 80..207)
; Stored in arena_grid[0..159] (row*10 + col; 0=empty, 1=basalt $6C, 2=magma $6D)
; Active Tetromino: b_var0=piece_type(0..6), b_var1=rot(0..3), b_var2=px(0..9), b_var3=py(0..15), b_var4=drop_tmr

b3_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr

    ldy #$00
@pl: lda b3_pals,y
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
    lda #<b3_hud1
    sta ptr0
    lda #>b3_hud1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #<b3_hud2
    sta ptr0
    lda #>b3_hud2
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

    ; Draw Towering MONOLITH-K Furnace Crown across rows 4..8 (cols 9..22)
    ldy #$04
@cr_r:
    tya
    pha
    jsr b3_row_addr
    lda #$6F
    ldx #14
@cr_c: sta PPUDATA
    dex
    bne @cr_c
    pla
    tay
    iny
    cpy #$09
    bne @cr_r

    ; Draw Crucible Well Steel Walls (cols 10 and 21, rows 10..26) & Bottom Floor (row 26)
    ldy #10
@wl_r:
    tya
    pha
    jsr b3_well_row_addr
    lda #$6F
    sta PPUDATA
    lda #$20
    ldx #10
@wl_e: sta PPUDATA
    dex
    bne @wl_e
    lda #$6F
    sta PPUDATA
    pla
    tay
    iny
    cpy #26
    bne @wl_r

    ; Floor row 26
    ldy #26
    jsr b3_well_row_addr
    lda #$6F
    ldx #12
@fl: sta PPUDATA
    dex
    bne @fl

    ; Clear 10x16 arena_grid & pre-fill 1 near-complete starter row (8/10 filled) for fast action!
    ldx #159
    lda #$00
@cg: sta arena_grid,x
    dex
    bne @cg
    sta arena_grid+0
    ; Pre-populate bottom row (row 15 = idx 150..159) with 6 blocks so player scores a quick first clear!
    lda #$01
    sta arena_grid+150
    sta arena_grid+151
    sta arena_grid+152
    sta arena_grid+157
    sta arena_grid+158
    sta arena_grid+159
    jsr b3_redraw_well_direct

    lda #B3_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    sta b_var5          ; line-clear flash timer
    sta scroll_x
    sta scroll_y
    lda max_pilot_hp
    bne @ho
    lda #$06
@ho: sta pl_hp
    lda #$01
    sta hud_dirty
    jsr b3_spawn_piece

    lda #SONG_TETRA_RAVE
    jsr call_audio_play_song
    jmp ppu_on

b3_pals:
    .byte $0F,$06,$16,$27,  $0F,$07,$27,$37,  $0F,$00,$10,$30,  $0F,$0C,$2C,$30
    .byte $0F,$01,$21,$30,  $0F,$06,$27,$37,  $0F,$06,$16,$30,  $0F,$0C,$27,$30

b3_hud1: .byte "KAEL:       MONOLITH-K:       ", 0
b3_hud2: .byte "PH:1 L/R:MV A:ROT B:SLAM/SHOT ", 0

; Set PPUADDR to (row Y, col 9)
b3_row_addr:
    lda #$00
    sta ptr2+1
    tya
    asl a
    rol ptr2+1
    asl a
    rol ptr2+1
    asl a
    rol ptr2+1
    asl a
    rol ptr2+1
    asl a
    rol ptr2+1
    clc
    adc #$09
    sta ptr2
    lda ptr2+1
    adc #$20
    sta ptr2+1
    lda PPUSTATUS
    lda ptr2+1
    sta PPUADDR
    lda ptr2
    sta PPUADDR
    rts

; Set PPUADDR to (row Y, col 10)
b3_well_row_addr:
    lda #$00
    sta ptr2+1
    tya
    asl a
    rol ptr2+1
    asl a
    rol ptr2+1
    asl a
    rol ptr2+1
    asl a
    rol ptr2+1
    asl a
    rol ptr2+1
    clc
    adc #10
    sta ptr2
    lda ptr2+1
    adc #$20
    sta ptr2+1
    lda PPUSTATUS
    lda ptr2+1
    sta PPUADDR
    lda ptr2
    sta PPUADDR
    rts

b3_redraw_well_direct:
    ldx #$00            ; well row 0..15
@rw:
    txa
    pha
    clc
    adc #10             ; screen row 10..25
    tay
    jsr b3_well_row_addr
    lda #$6F
    sta PPUDATA
    pla
    tax
    pha
    ; offset = x * 10
    txa
    asl a
    sta tmp0            ; x*2
    asl a
    asl a               ; x*8
    clc
    adc tmp0
    tay
    ldx #10
@cl:
    lda arena_grid,y
    beq @em
    cmp #$02
    beq @mg
    lda #$6C            ; Basalt block
    jmp @wr
@mg: lda #$6D           ; Magma block
    jmp @wr
@em: lda #$20
@wr: sta PPUDATA
    iny
    dex
    bne @cl
    pla
    tax
    inx
    cpx #16
    bne @rw
    rts

; ---------------------------------------------------------------------
; TETROMINO SHAPES (7 pieces x 4 rotations -> 4 (dx,dy) pairs packed as (dy<<4)|dx in 0..3!)
; Pieces: 0=I, 1=O, 2=T, 3=L, 4=J, 5=S, 6=Z
; ---------------------------------------------------------------------
b3_shapes:
    ; 0: I (horiz / vert)
    .byte $10,$11,$12,$13,  $01,$11,$21,$31,  $10,$11,$12,$13,  $01,$11,$21,$31
    ; 1: O
    .byte $00,$01,$10,$11,  $00,$01,$10,$11,  $00,$01,$10,$11,  $00,$01,$10,$11
    ; 2: T
    .byte $01,$10,$11,$12,  $01,$11,$12,$21,  $10,$11,$12,$21,  $01,$10,$11,$21
    ; 3: L
    .byte $02,$10,$11,$12,  $01,$11,$21,$22,  $10,$11,$12,$20,  $00,$01,$11,$21
    ; 4: J
    .byte $00,$10,$11,$12,  $01,$02,$11,$21,  $10,$11,$12,$22,  $01,$11,$20,$21
    ; 5: S
    .byte $01,$02,$10,$11,  $01,$11,$12,$22,  $01,$02,$10,$11,  $01,$11,$12,$22
    ; 6: Z
    .byte $00,$01,$11,$12,  $02,$11,$12,$21,  $00,$01,$11,$12,  $02,$11,$12,$21

b3_spawn_piece:
    lda rng_lo
    and #$07
    cmp #$07
    bcc @ok
    lda #$00            ; I-bar bonus!
@ok: sta b_var0         ; piece 0..6
    lda #$00
    sta b_var1          ; rot 0
    sta b_var3          ; py = 0
    lda #$03
    sta b_var2          ; px = 3
    lda #18
    sec
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    sta b_var4
    rts

; Compute shape offset = piece*16 + rot*4 into Y
b3_shape_off:
    lda b_var0
    asl a
    asl a
    asl a
    asl a
    sta tmp0
    lda b_var1
    asl a
    asl a
    clc
    adc tmp0
    tay
    rts

; Test if active piece fits at (tmp2=px, tmp3=py, b_var1=rot). Returns C=0 OK, C=1 COLLIDE!
b3_can_place:
    jsr b3_shape_off
    ldx #$04
@lp:
    lda b3_shapes,y
    pha
    and #$0F
    clc
    adc tmp2            ; cx
    bmi @bad
    cmp #10
    bcs @bad
    sta tmp4            ; cx
    pla
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc tmp3            ; cy
    cmp #16
    bcs @bad_np
    ; idx = cy*10 + cx
    asl a
    sta tmp0
    asl a
    asl a
    clc
    adc tmp0
    clc
    adc tmp4
    stx tmp0
    tax
    lda arena_grid,x
    bne @bad_np
    ldx tmp0
    iny
    dex
    bne @lp
    clc
    rts
@bad:
    pla
@bad_np:
    sec
    rts

; ---------------------------------------------------------------------
; BOSS 3 FRAME TICK
; ---------------------------------------------------------------------
b3_tick:
    lda boss_hit_fl
    beq @nh
    dec boss_hit_fl
@nh:
    lda boss_state
    cmp #$03
    bne @alive
    dec boss_tmr
    bne @d_dr
    jmp boss_finish_victory
@d_dr:
    lda boss_tmr
    and #$07
    bne @dr_ret
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
@dr_ret:
    jmp b3_draw_sprites

@alive:
    ; Left/Right shift piece
    lda pad1_new
    and #BTN_LEFT
    beq @cr
    lda b_var2
    sec
    sbc #$01
    sta tmp2
    lda b_var3
    sta tmp3
    jsr b3_can_place
    bcs @ca
    dec b_var2
    lda #SFX_MOVE
    jsr call_audio_play_sfx
    jmp @ca
@cr:
    lda pad1_new
    and #BTN_RIGHT
    beq @ca
    lda b_var2
    clc
    adc #$01
    sta tmp2
    lda b_var3
    sta tmp3
    jsr b3_can_place
    bcs @ca
    inc b_var2
    lda #SFX_MOVE
    jsr call_audio_play_sfx

    ; A or UP rotates piece 90°!
@ca:
    lda pad1_new
    and #(BTN_A | BTN_UP)
    beq @cb
    lda b_var1
    pha
    clc
    adc #$01
    and #$03
    sta b_var1
    lda b_var2
    sta tmp2
    lda b_var3
    sta tmp3
    jsr b3_can_place
    bcc @rot_ok
    pla
    sta b_var1
    jmp @cb
@rot_ok:
    pla
    lda #SFX_BLIP
    jsr call_audio_play_sfx

    ; B button: Hard-Drop Slam! (+ chips 1 dmg on Furnace Crown when landing cleanly!)
@cb:
    lda pad1_new
    and #BTN_B
    beq @grav
@slam_lp:
    lda b_var2
    sta tmp2
    lda b_var3
    clc
    adc #$01
    sta tmp3
    jsr b3_can_place
    bcs @do_lock
    inc b_var3
    jmp @slam_lp

@grav:
    ; Soft drop with DOWN
    lda pad1
    and #BTN_DOWN
    beq @g_norm
    lda #$01
    sta b_var4
@g_norm:
    dec b_var4
    bne @end_tick
    lda #18
    sec
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    sta b_var4
    lda b_var2
    sta tmp2
    lda b_var3
    clc
    adc #$01
    sta tmp3
    jsr b3_can_place
    bcs @do_lock
    inc b_var3
    jmp @end_tick

@do_lock:
    jsr b3_lock_piece
    jsr b3_check_lines
    ; Small 1 dmg chip per slammed piece + HUGE -10 dmg per Seismic Line-Clear!
    lda #$01
    jsr b3_damage_boss
    lda boss_state
    cmp #$03
    beq @end_tick
    jsr b3_spawn_piece
    ; Check top-out: if new piece collides, Monolith-K punches Kael (-1 HP) & clears top 6 rows!
    lda b_var2
    sta tmp2
    lda b_var3
    sta tmp3
    jsr b3_can_place
    bcc @end_tick
    dec pl_hp
    bne @clear_top
    jmp boss_finish_defeat
@clear_top:
    lda #$01
    sta hud_dirty
    ldx #59
    lda #$00
@ct: sta arena_grid,x
    dex
    bpl @ct
    jsr ppu_off
    jsr b3_redraw_well_direct
    jsr ppu_on

@end_tick:
    jsr b3_update_hud
    jmp b3_draw_sprites

; Lock active piece into arena_grid & queue its 4 tiles to VRAM!
b3_lock_piece:
    jsr b3_shape_off
    ldx #$04
@lp:
    tya
    pha                 ; save shape table index Y
    txa
    pha                 ; save cell counter X
    lda b3_shapes,y
    pha
    and #$0F
    clc
    adc b_var2
    sta tmp4            ; cx
    pla
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc b_var3
    sta tmp3            ; cy
    ; idx = cy*10 + cx
    asl a
    sta tmp0
    asl a
    asl a
    clc
    adc tmp0
    clc
    adc tmp4
    tax
    lda #$01
    ldy boss_phase
    beq @st_c
    lda #$02            ; Phase 2+ glowing Magma blocks!
@st_c:
    sta arena_grid,x
    ; Queue tile to screen at (row = cy + 10, col = cx + 11)
    lda tmp3
    clc
    adc #10
    sta ptr1
    lda #$00
    sta ptr1+1
    asl ptr1
    rol ptr1+1
    asl ptr1
    rol ptr1+1
    asl ptr1
    rol ptr1+1
    asl ptr1
    rol ptr1+1
    asl ptr1
    rol ptr1+1
    lda ptr1
    clc
    adc #11
    clc
    adc tmp4
    tay
    lda ptr1+1
    adc #$20
    tax
    lda #$6C
    jsr vram_queue_byte
    pla
    tax                 ; restore cell counter X
    pla
    tay                 ; restore shape table index Y
    iny
    dex
    bne @lp
    lda #SFX_EJECT
    jmp call_audio_play_sfx

; Scan all 16 rows for full 10-cell rows -> SEISMIC LINE-CLEAR (-10 BOSS DMG EACH)!
b3_check_lines:
    lda #$00
    sta b_var6          ; cleared count
    ldx #15             ; scan bottom to top
@r_lp:
    ; offset = x * 10
    txa
    asl a
    sta tmp0
    asl a
    asl a
    clc
    adc tmp0
    tay
    ldx #10
@c_lp:
    lda arena_grid,y
    beq @row_not_full
    iny
    dex
    bne @c_lp
    ; FULL ROW FOUND! Shift everything above down 10 bytes!
    inc b_var6
    dey                 ; last cell of full row
@sh_lp:
    cpy #10
    bcc @clr_r0
    lda arena_grid-10,y
    sta arena_grid,y
    dey
    jmp @sh_lp
@clr_r0:
    lda #$00
@z0: sta arena_grid,y
    dey
    bpl @z0
    ; Re-check same bottom row index!
    ldx #15
    jmp @r_lp

@row_not_full:
    ; Recover row X from (tmp0 / 2)
    lda tmp0
    lsr a
    tax
    dex
    bpl @r_lp

    lda b_var6
    beq @no_clr
    ; Refresh well & blast Monolith-K for -10 HP per line!
    jsr ppu_off
    jsr b3_redraw_well_direct
    jsr ppu_on
@dmg_lp:
    lda #10
    jsr b3_damage_boss
    dec b_var6
    bne @dmg_lp
@no_clr:
    rts

b3_damage_boss:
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

b3_update_hud:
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

b3_draw_sprites:
    ; 1. Monolith-K Glowing Furnace Eyes (left x=104, right x=136, y=44)
    lda #104
    sta tmp0
    lda #44
    sta tmp1
    lda #$0C
    sta tmp2
    lda #$01
    ldy boss_hit_fl
    beq @e1
    lda #$02
@e1: sta tmp3
    jsr oam_push_16x16
    lda #136
    sta tmp0
    lda #44
    sta tmp1
    lda #$0C
    sta tmp2
    jsr oam_push_16x16

    ; 2. Active Falling Tetromino (4 bright 8x8 glowing block sprites!)
    jsr b3_shape_off
    ldx #$04
@tl:
    lda b3_shapes,y
    pha
    and #$0F
    clc
    adc b_var2
    asl a
    asl a
    asl a
    clc
    adc #88             ; col 11 * 8 = 88
    sta tmp0
    pla
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc b_var3
    asl a
    asl a
    asl a
    clc
    adc #80             ; row 10 * 8 = 80
    sta tmp1
    lda #$20
    sta tmp2
    lda #$03
    sta tmp3
    tya
    pha
    txa
    pha
    jsr oam_push
    pla
    tax
    pla
    tay
    iny
    dex
    bne @tl
    rts
