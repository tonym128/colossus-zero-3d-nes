; =====================================================================
; COLOSSUS ZERO — BOSS 3: MONOLITH-K (BANK10 @ $8000)
; PUZZLE POP CRUCIBLE! — Hyper-Techno Rave
; Aim Kael's Prism Orb Cannon (LEFT/RIGHT), Swap Orb (A), Fire (B)!
; Match 3+ same-color Crystal Orbs (Cyan Bubble / Ruby Gem / Gold Star)
; to POP clusters & drop floating orbs to shatter Monolith-K's Crown!
; =====================================================================

.segment "BANK10"

B3_MAX_HP = 36

; 7x6 Orb Grid stored in arena_grid[0..41] (idx = row*7 + col):
;   0 = empty
;   1 = Cyan Bubble   (BG tiles $80..$83, pal 3; SPR tiles $32..$35, pal 3)
;   2 = Ruby Gem      (BG tiles $84..$87, pal 0; SPR tiles $36..$39, pal 0)
;   3 = Gold StarCore (BG tiles $88..$8B, pal 1; SPR tiles $3A..$3D, pal 1)
;   4 = Obsidian Rock (BG tiles $8C..$8F, pal 2 — Phase 3 crust, cracks on adjacent pop!)
; BFS Scratch inside arena_grid:
;   arena_grid+$40..$69 (42B): visited flags
;   arena_grid+$80..$BF (64B): BFS queue
;
; Screen geometry (EVENxEVEN aligned for true per-orb NES color palettes!):
;   Monolith-K Crown : cols 6..23, rows 4..9  (2 glowing eyes at x=96,128 y=48)
;   Left/Right Walls : cols 6..7 & cols 22..23, rows 10..25
;   7x6 Orb Grid     : cols 8..21 (X=64..175), rows 10..21 (Y=80..175)
;   Hazard Line      : row 22 (cols 8..21, Y=176)
;   Orb Launcher     : bottom center X=112, Y=192
;
; Variables:
;   b_var0 = aim_idx (0..8; 4 = straight up)
;   b_var1 = cur_orb (1..3)
;   b_var2 = next_orb (1..3)
;   b_var3 = shot_act (0=ready, 1=flying)
;   b_var4 = shot_x (64..160)
;   b_var5 = shot_y (80..192)
;   b_var6 = shot_dx (signed)
;   b_var7 = shot_dy (signed)
;   dan_x+0 = shots_to_drop (countdown to ceiling slam!)
;   dan_x+1 = aim_repeat_tmr
;   dan_x+2 = pop_fx_tmr
;   dan_x+3 = pop_fx_x
;   dan_y+3 = pop_fx_y

B3_VIS = arena_grid + $40
B3_QUE = arena_grid + $80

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

    ; Reset Boss 3 state BEFORE drawing board!
    lda #B3_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    sta b_var3          ; shot_act = 0
    sta dan_x+1         ; aim repeat timer
    sta dan_x+2         ; pop fx timer
    sta pl_invuln
    sta scroll_x
    sta scroll_y
    lda #$04
    sta b_var0          ; aim straight up!
    sta dan_x+0         ; 4 shots until first ceiling drop
    lda #$01
    sta b_var1          ; cur_orb = Cyan Bubble (lines up straight up for instant Match-3 POP!)
    lda #$03
    sta b_var2          ; next_orb = Gold Star-Core (lines up right for instant 2nd POP!)
    lda max_pilot_hp
    bne @ho
    lda #$06
@ho: sta pl_hp
    lda #$01
    sta hud_dirty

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

    ; Draw Towering MONOLITH-K Volcanic Furnace Crown (cols 6..23, rows 4..9)
    ldy #$04
@cr_r:
    tya
    pha
    jsr b3_set_row_col6
    lda #$6F
    ldx #18
@cr_c: sta PPUDATA
    dex
    bne @cr_c
    pla
    tay
    iny
    cpy #10
    bne @cr_r

    ; Draw Crucible Side Armor Walls (cols 6..7 and 22..23, rows 10..25)
    ldy #10
@wl_r:
    tya
    pha
    jsr b3_set_row_col6
    lda #$6F
    sta PPUDATA
    sta PPUDATA
    lda #$20
    ldx #14
@wl_e: sta PPUDATA
    dex
    bne @wl_e
    lda #$6F
    sta PPUDATA
    sta PPUDATA
    pla
    tay
    iny
    cpy #26
    bne @wl_r

    ; Hazard laser floor bar across row 22 (cols 8..21 -> $22C8)
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$C8
    sta PPUADDR
    lda #$02
    ldx #14
@hz: sta PPUDATA
    dex
    bne @hz

    ; Launcher base & labels: "DROP:" on left (row 24, col 1 -> $2301), "NEXT" on right (row 22, col 25 -> $22D9)
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$01
    sta PPUADDR
    lda #<b3_lbl_drop
    sta ptr0
    lda #>b3_lbl_drop
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$D9
    sta PPUADDR
    lda #<b3_lbl_next
    sta ptr0
    lda #>b3_lbl_next
    sta ptr0+1
    jsr ppu_write_str

    ; Populate inviting starter 7x6 Crystal Orb layout (3 colorful rows with juicy match pairs!)
    ldx #$00
@sg: lda b3_starter_grid,x
    sta arena_grid,x
    inx
    cpx #42
    bne @sg

    jsr b3_redraw_board_direct

    lda #SONG_PRISM_RAVE
    jsr call_audio_play_song
    jmp ppu_on

b3_pals:
    ; BG: 0=Ruby/HUD(Red+White), 1=Gold Star, 2=Obsidian Steel, 3=Cyan Bubble
    .byte $0F,$06,$16,$30,  $0F,$07,$27,$37,  $0F,$00,$10,$30,  $0F,$0C,$2C,$30
    ; SPR: 0=Ruby Orb, 1=Gold Orb/Eyes, 2=Kael/Aim, 3=Cyan Orb
    .byte $0F,$06,$16,$30,  $0F,$07,$27,$37,  $0F,$01,$21,$30,  $0F,$0C,$2C,$30

b3_hud1:     .byte "KAEL:       MONOLITH-K:       ", 0
b3_hud2:     .byte "PH:1 AIM:L/R SWAP:A POP:B     ", 0
b3_lbl_drop: .byte "DRP:4", 0
b3_lbl_next: .byte "NEXT", 0

; Handcrafted starter 7x6 layout (ZERO pre-existing 3-matches; clean pairs ready to pop!):
;   Center col 3: Cyan pair (3,1)+(3,2)  -> fire Cyan straight up for instant 3-orb POP!
;   Right  col 5: Gold pair (5,1)+(5,2)  -> aim right & fire Gold for 2nd 3-orb POP!
;   Left   col 1: Ruby pair (1,0)+(1,1)  -> pop or bank off left wall!
; 1=Cyan, 2=Ruby, 3=Gold
b3_starter_grid:
    .byte 3, 2, 3, 2, 3, 1, 2   ; row 0
    .byte 1, 2, 3, 1, 2, 3, 1   ; row 1
    .byte 0, 1, 0, 1, 0, 3, 0   ; row 2
    .byte 0, 0, 0, 0, 0, 0, 0   ; row 3
    .byte 0, 0, 0, 0, 0, 0, 0   ; row 4
    .byte 0, 0, 0, 0, 0, 0, 0   ; row 5

; Lookup tables for 7x6 grid!
b3_row_mul7: .byte 0, 7, 14, 21, 28, 35
b3_col_x:    .byte 64, 80, 96, 112, 128, 144, 160
b3_row_y:    .byte 80, 96, 112, 128, 144, 160
b3_row_hi:   .byte $21, $21, $21, $22, $22, $22
b3_row_lo:   .byte $40, $80, $C0, $00, $40, $80

; 9 crisp aim angles (0=far left .. 4=straight up .. 8=far right)
b3_dx_tbl:   .byte $FD, $FE, $FE, $FF, $00, $01, $02, $02, $03
b3_dy_tbl:   .byte $FE, $FE, $FD, $FD, $FD, $FD, $FD, $FE, $FE

; Orb type (0..4) -> BG base tile, BG palette, SPR base tile, SPR palette
b3_orb_bg_tile:  .byte $20, $80, $84, $88, $8C
b3_orb_bg_pal:   .byte $02, $03, $00, $01, $02
b3_orb_spr_tile: .byte $32, $32, $36, $3A, $32
b3_orb_spr_pal:  .byte $03, $03, $00, $01, $02

; Set PPUADDR to (row Y, col 6)
b3_set_row_col6:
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
    adc #$06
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

; Compute cell (col=tmp0, row=tmp1) top-left PPU addr into ptr1
b3_cell_ppu_addr:
    ldx tmp1
    lda b3_row_hi,x
    sta ptr1+1
    lda tmp0
    asl a
    clc
    adc #$08
    clc
    adc b3_row_lo,x
    sta ptr1
    bcc @ok
    inc ptr1+1
@ok:
    rts

; Compute palette (0..3) for 16x16 attribute quadrant (X=qx 0..15, Y=qy 0..14) -> A
b3_quad_pal:
    cpy #$02
    bcc @hud            ; rows 0..3 -> pal 0
    cpy #$05
    bcc @chk_crown      ; rows 4..9
    cpy #11
    bcs @chk_wall       ; rows 22..29
    ; Inside orb grid rows (qy = 5..10)! Check cols (qx = 4..10)
    cpx #$04
    bcc @chk_wall
    cpx #11
    bcs @chk_wall
    ; Exact orb cell: c = qx - 4, r = qy - 5!
    txa
    sec
    sbc #$04
    sta tmp0            ; c
    tya
    sec
    sbc #$05
    tax
    lda b3_row_mul7,x
    clc
    adc tmp0
    tax
    lda arena_grid,x
    tax
    lda b3_orb_bg_pal,x
    rts
@chk_crown:
    cpx #$03
    bcc @hud
    cpx #12
    bcs @hud
    lda #$02            ; Obsidian Crown pal 2!
    rts
@chk_wall:
    cpy #13
    bcs @hud
    cpx #$03
    beq @wall
    cpx #11
    beq @wall
    lda #$00
    rts
@wall:
    lda #$02            ; Obsidian Crucible Walls pal 2!
    rts
@hud:
    lda #$00
    rts

; Compute full attribute byte for block (tmp3=ax 0..7, tmp4=ay 0..7) -> A!
; (Uses ptr2 as accumulator so safe from tmp0/X/Y inside b3_quad_pal!)
b3_calc_attr_byte:
    lda #$00
    sta ptr2
    ; TL: (ax*2, ay*2)
    lda tmp3
    asl a
    tax
    lda tmp4
    asl a
    tay
    jsr b3_quad_pal
    sta ptr2
    ; TR: (ax*2+1, ay*2)
    lda tmp3
    asl a
    clc
    adc #$01
    tax
    lda tmp4
    asl a
    tay
    jsr b3_quad_pal
    asl a
    asl a
    ora ptr2
    sta ptr2
    ; BL: (ax*2, ay*2+1)
    lda tmp3
    asl a
    tax
    lda tmp4
    asl a
    clc
    adc #$01
    tay
    jsr b3_quad_pal
    asl a
    asl a
    asl a
    asl a
    ora ptr2
    sta ptr2
    ; BR: (ax*2+1, ay*2+1)
    lda tmp3
    asl a
    clc
    adc #$01
    tax
    lda tmp4
    asl a
    clc
    adc #$01
    tay
    jsr b3_quad_pal
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    ora ptr2
    rts

; Full direct redraw of all 42 16x16 orbs + all 64 attribute bytes (PPU OFF!)
b3_redraw_board_direct:
    lda #$00
    sta tmp1            ; row 0..5
@rlp:
    lda #$00
    sta tmp0            ; col 0..6
@clp:
    jsr b3_cell_ppu_addr ; ptr1 = TL PPU addr
    ldx tmp1
    lda b3_row_mul7,x
    clc
    adc tmp0
    tax
    lda arena_grid,x
    beq @empty
    tax
    lda b3_orb_bg_tile,x
    sta ptr2
    ; Top row: TL, TR
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR
    lda ptr2
    sta PPUDATA
    clc
    adc #$01
    sta PPUDATA
    ; Bottom row (ptr1 + 32): BL, BR
    lda ptr1
    clc
    adc #32
    sta ptr1
    bcc @nb1
    inc ptr1+1
@nb1:
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR
    lda ptr2
    clc
    adc #$02
    sta PPUDATA
    clc
    adc #$01
    sta PPUDATA
    jmp @nx_c
@empty:
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR
    lda #$20
    sta PPUDATA
    sta PPUDATA
    lda ptr1
    clc
    adc #32
    sta ptr1
    bcc @nb2
    inc ptr1+1
@nb2:
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR
    lda #$20
    sta PPUDATA
    sta PPUDATA
@nx_c:
    inc tmp0
    lda tmp0
    cmp #$07
    beq @nx_r
    jmp @clp
@nx_r:
    inc tmp1
    lda tmp1
    cmp #$06
    beq @do_attr
    jmp @rlp

@do_attr:
    ; Write all 64 attribute bytes ($23C0..$23FF) cleanly!
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    lda #$00
    sta tmp4            ; ay 0..7
@ay_lp:
    lda #$00
    sta tmp3            ; ax 0..7
@ax_lp:
    jsr b3_calc_attr_byte
    sta PPUDATA
    inc tmp3
    lda tmp3
    cmp #$08
    bne @ax_lp
    inc tmp4
    lda tmp4
    cmp #$08
    bne @ay_lp
    rts

; Queue a single newly placed orb (col=tmp0, row=tmp1) + its 1 attribute byte into vram_buf!
b3_queue_single_orb:
    lda tmp0
    pha
    lda tmp1
    pha
    jsr b3_cell_ppu_addr ; ptr1 = TL PPU addr
    ldx tmp1
    lda b3_row_mul7,x
    clc
    adc tmp0
    tax
    lda arena_grid,x
    tax
    lda b3_orb_bg_tile,x
    sta ptr2            ; base tile (safe from vram_queue_byte!)
    ; TL
    lda ptr2
    ldx ptr1+1
    ldy ptr1
    jsr vram_queue_byte
    ; TR
    lda ptr2
    clc
    adc #$01
    ldx ptr1+1
    ldy ptr1
    iny
    jsr vram_queue_byte
    ; BL (ptr1 + 32)
    lda ptr1
    clc
    adc #32
    sta ptr1
    bcc @q1
    inc ptr1+1
@q1:
    lda ptr2
    clc
    adc #$02
    ldx ptr1+1
    ldy ptr1
    jsr vram_queue_byte
    ; BR
    lda ptr2
    clc
    adc #$03
    ldx ptr1+1
    ldy ptr1
    iny
    jsr vram_queue_byte
    ; Queue its 1 attribute byte! ax = (col + 4) >> 1, ay = (row + 5) >> 1
    pla                 ; row
    clc
    adc #$05
    lsr a
    sta tmp4            ; ay
    pla                 ; col
    clc
    adc #$04
    lsr a
    sta tmp3            ; ax
    jsr b3_calc_attr_byte
    pha                 ; save attr byte
    lda tmp4
    asl a
    asl a
    asl a
    clc
    adc tmp3
    clc
    adc #$C0
    tay
    ldx #$23
    pla
    jmp vram_queue_byte

; ---------------------------------------------------------------------
; BOSS 3 FRAME TICK
; ---------------------------------------------------------------------
b3_tick:
    lda pl_invuln
    beq @ni
    dec pl_invuln
@ni:
    lda boss_hit_fl
    beq @nh
    dec boss_hit_fl
@nh:
    lda dan_x+2         ; pop fx timer
    beq @nf
    dec dan_x+2
@nf:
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
    ; Aim Cannon Left / Right (supports tap AND smooth held auto-repeat!)
    lda pad1_new
    and #BTN_LEFT
    bne @aim_l
    lda pad1_new
    and #BTN_RIGHT
    bne @aim_r
    lda pad1
    and #(BTN_LEFT | BTN_RIGHT)
    beq @aim_rst
    inc dan_x+1
    lda dan_x+1
    cmp #$07
    bcc @chk_swap
    lda #$00
    sta dan_x+1
    lda pad1
    and #BTN_LEFT
    bne @aim_l
    jmp @aim_r
@aim_rst:
    lda #$00
    sta dan_x+1
    jmp @chk_swap

@aim_l:
    lda #$00
    sta dan_x+1
    lda b_var0
    beq @chk_swap
    dec b_var0
    lda #SFX_MOVE
    jsr call_audio_play_sfx
    jmp @chk_swap
@aim_r:
    lda #$00
    sta dan_x+1
    lda b_var0
    cmp #$08
    bcs @chk_swap
    inc b_var0
    lda #SFX_MOVE
    jsr call_audio_play_sfx

    ; A Button: Tactical Swap Current Orb <-> Next Orb!
@chk_swap:
    lda b_var3          ; can't swap mid-flight
    bne @upd_shot
    lda pad1_new
    and #BTN_A
    beq @chk_fire
    lda b_var1
    ldx b_var2
    stx b_var1
    sta b_var2
    lda #SFX_BLIP
    jsr call_audio_play_sfx

    ; B Button: Fire Prism Orb!
@chk_fire:
    lda pad1_new
    and #BTN_B
    beq @end_tick
    lda #$01
    sta b_var3          ; shot_act = 1
    lda #112
    sta b_var4          ; shot_x = center launcher
    lda #188
    sta b_var5          ; shot_y = launcher muzzle
    ldx b_var0
    lda b3_dx_tbl,x
    sta b_var6
    lda b3_dy_tbl,x
    sta b_var7
    lda #SFX_SHOT
    jsr call_audio_play_sfx
    jmp @end_tick

    ; Update Flying Orb (moves 2 sub-steps per frame for snappy arcade speed & zero tunneling!)
@upd_shot:
    jsr b3_step_shot
    lda b_var3
    beq @end_tick
    jsr b3_step_shot

@end_tick:
    jsr b3_update_hud
    jmp b3_draw_sprites

; Advance flying orb 1 crisp sub-step: wall-bounce + ceiling/orb collision + snap + pop!
b3_step_shot:
    lda b_var4
    clc
    adc b_var6
    sta b_var4
    ; Left wall bounce (X < 64)
    cmp #64
    bcs @chk_rw
    lda #64
    sta b_var4
    lda #$00
    sec
    sbc b_var6
    sta b_var6
    lda #SFX_BLIP
    jsr call_audio_play_sfx
    jmp @mv_y
@chk_rw:
    ; Right wall bounce (X > 160)
    cmp #161
    bcc @mv_y
    lda #160
    sta b_var4
    lda #$00
    sec
    sbc b_var6
    sta b_var6
    lda #SFX_BLIP
    jsr call_audio_play_sfx

@mv_y:
    lda b_var5
    clc
    adc b_var7
    sta b_var5
    ; Hit Ceiling (Y <= 80)?
    cmp #81
    bcc @do_snap_ceil

    ; Check collision against every occupied orb in arena_grid[0..41]!
    ldy #$00            ; row 0..5
@cr_lp:
    lda b3_row_y,y
    sec
    sbc b_var5
    clc
    adc #11
    cmp #23             ; |row_y - shot_y| <= 11?
    bcs @cr_nx
    ldx #$00            ; col 0..6
@cc_lp:
    lda b3_row_mul7,y
    clc
    adc b3_col_0to6,x
    stx tmp2
    tax
    lda arena_grid,x
    beq @cc_empty
    ldx tmp2
    lda b3_col_x,x
    sec
    sbc b_var4
    clc
    adc #11
    cmp #23             ; |col_x - shot_x| <= 11?
    bcc @hit_orb
    jmp @cc_nx
@cc_empty:
    ldx tmp2
@cc_nx:
    inx
    cpx #$07
    bne @cc_lp
@cr_nx:
    iny
    cpy #$06
    bne @cr_lp
    rts

@do_snap_ceil:
    lda #80
    sta b_var5
    jmp @snap_now

@hit_orb:
    ; Rewind 1 sub-step so orb snaps cleanly into the adjacent empty cell!
    lda b_var4
    sec
    sbc b_var6
    sta b_var4
    lda b_var5
    sec
    sbc b_var7
    sta b_var5

@snap_now:
    ; Convert (shot_x, shot_y) -> nearest grid cell (col=tmp0 0..6, row=tmp1 0..5)
    lda b_var4
    sec
    sbc #56             ; shot_x - 64 + 8
    bcs @cx_ok
    lda #$00
@cx_ok:
    lsr a
    lsr a
    lsr a
    lsr a
    cmp #$07
    bcc @cx_c
    lda #$06
@cx_c:
    sta tmp0            ; col

    lda b_var5
    sec
    sbc #72             ; shot_y - 80 + 8
    bcs @cy_ok
    lda #$00
@cy_ok:
    lsr a
    lsr a
    lsr a
    lsr a
    cmp #$06
    bcc @cy_c
    lda #$05
@cy_c:
    sta tmp1            ; row

    ; If target cell is occupied, probe (col,row+1), (col-1,row), (col+1,row), (col,row-1)
    jsr b3_find_empty_near
    ; Store orb into arena_grid[row*7 + col]!
    ldx tmp1
    lda b3_row_mul7,x
    clc
    adc tmp0
    tax
    lda b_var1
    sta arena_grid,x
    stx ptr2            ; save placed cell index!

    ; Deactivate shot & advance queue (cur = next, roll smart new next!)
    lda #$00
    sta b_var3
    lda b_var2
    sta b_var1
    jsr b3_roll_orb
    sta b_var2

    ; Run BFS Match-3+ Pop + Floating Drop Check!
    ldx ptr2
    jsr b3_resolve_pop
    bcs @did_pop
    ; No pop: live-queue just this 1 placed orb (zero flicker!)
    jsr b3_queue_single_orb
    lda #SFX_EJECT
    jsr call_audio_play_sfx
    jmp @after_shot

@did_pop:
    ; Popped! Redraw board cleanly & deal seismic damage!
    jsr ppu_off
    jsr b3_redraw_board_direct
    jsr ppu_on
    lda boss_state
    cmp #$03
    beq @done_step

@after_shot:
    ; Decrement shots-until-ceiling-drop!
    dec dan_x+0
    lda #$01
    sta hud_dirty
    lda dan_x+0
    bne @done_step
    ; Reset drop counter (4 in PH1, 3 in PH2, 2 in PH3) & SLAM CEILING DOWN 1 ROW!
    lda #$04
    sec
    sbc boss_phase
    cmp #$02
    bcs @dr_ok
    lda #$02
@dr_ok:
    sta dan_x+0
    jsr b3_ceiling_drop
@done_step:
    rts

b3_col_0to6: .byte 0, 1, 2, 3, 4, 5, 6

; Ensure (tmp0=col, tmp1=row) points to an empty cell if occupied!
b3_find_empty_near:
    ldx tmp1
    lda b3_row_mul7,x
    clc
    adc tmp0
    tax
    lda arena_grid,x
    beq @ok
    ; Try row+1
    lda tmp1
    cmp #$05
    bcs @try_l
    ldx tmp1
    inx
    lda b3_row_mul7,x
    clc
    adc tmp0
    tax
    lda arena_grid,x
    bne @try_l
    inc tmp1
    rts
@try_l:
    lda tmp0
    beq @try_r
    ldx tmp1
    lda b3_row_mul7,x
    clc
    adc tmp0
    sec
    sbc #$01
    tax
    lda arena_grid,x
    bne @try_r
    dec tmp0
    rts
@try_r:
    lda tmp0
    cmp #$06
    bcs @try_u
    ldx tmp1
    lda b3_row_mul7,x
    clc
    adc tmp0
    clc
    adc #$01
    tax
    lda arena_grid,x
    bne @try_u
    inc tmp0
    rts
@try_u:
    lda tmp1
    beq @ok
    dec tmp1
@ok:
    rts

; Roll next orb color (1..3) with smart bias toward colors currently present on board!
b3_roll_orb:
    lda rng_lo
    clc
    adc frame_lo
    and #$03
    beq @f1
    cmp #$04
    bcc @ok
@f1: lda #$01
@ok:
    ; If board has at least 1 of this color, use it; else pick first color found on board!
    sta tmp2
    ldx #41
@sc: lda arena_grid,x
    cmp tmp2
    beq @ret
    dex
    bpl @sc
    ldx #41
@sc2: lda arena_grid,x
    beq @n2
    cmp #$04
    bcs @n2
    rts
@n2: dex
    bpl @sc2
    lda tmp2
@ret:
    rts

; ---------------------------------------------------------------------
; BFS MATCH-3+ POP + FLOATING ORB DROP AVALANCHE!
; Input: X = placed cell index (0..41). Returns C=1 if >=3 popped (and boss damaged!), C=0 otherwise.
; ---------------------------------------------------------------------
b3_resolve_pop:
    lda tmp0
    pha
    lda tmp1
    pha
    stx tmp3            ; start idx
    lda arena_grid,x
    sta tmp4            ; target color (1..3)

    ; Clear B3_VIS[0..41]
    ldy #41
    lda #$00
@cv: sta B3_VIS,y
    dey
    bpl @cv

    ; Seed BFS queue with start idx
    ldx tmp3
    lda #$01
    sta B3_VIS,x
    txa
    sta B3_QUE+0
    lda #$00
    sta ptr0            ; head
    lda #$01
    sta ptr0+1          ; tail (= match_count!)

@bfs_lp:
    lda ptr0
    cmp ptr0+1
    beq @bfs_done
    tax
    lda B3_QUE,x        ; cur idx
    inc ptr0
    sta ptr1            ; cur idx
    ; Decode col & row of cur idx via table!
    tax
    lda b3_idx_col,x
    sta ptr1+1          ; cur col
    ; Left neighbor (col > 0 -> idx - 1)
    beq @n_r
    lda ptr1
    sec
    sbc #$01
    jsr b3_try_enq_match
@n_r:
    lda ptr1+1
    cmp #$06
    bcs @n_u
    lda ptr1
    clc
    adc #$01
    jsr b3_try_enq_match
@n_u:
    lda ptr1
    cmp #$07
    bcc @n_d
    sec
    sbc #$07
    jsr b3_try_enq_match
@n_d:
    lda ptr1
    cmp #35
    bcs @bfs_lp
    clc
    adc #$07
    jsr b3_try_enq_match
    jmp @bfs_lp

@bfs_done:
    lda ptr0+1          ; match count!
    cmp #$03
    bcs @do_pop_all
    pla
    sta tmp1
    pla
    sta tmp0
    clc
    rts

@do_pop_all:
    ; Record pop explosion FX coordinates at placed orb!
    ldx tmp3
    lda b3_idx_col,x
    tay
    lda b3_col_x,y
    sta dan_x+3
    lda b3_idx_row,x
    tay
    lda b3_row_y,y
    sta dan_y+3
    lda #18
    sta dan_x+2

    ; Erase all matched orbs & crack adjacent Obsidian Stones (type 4)!
    ldy #$00
    sty tmp2            ; total_popped
@er_lp:
    cpy ptr0+1
    beq @chk_float
    lda B3_QUE,y
    tax
    lda #$00
    sta arena_grid,x
    inc tmp2
    ; Crack adjacent Obsidian Stones (type 4) in 4 directions!
    tya
    pha
    jsr b3_crack_adj_stone
    pla
    tay
    iny
    jmp @er_lp

@chk_float:
    ; 2nd BFS: Mark every non-empty orb reachable from Row 0 ceiling!
    ldy #41
    lda #$00
@cv2: sta B3_VIS,y
    dey
    bpl @cv2
    lda #$00
    sta ptr0            ; head
    sta ptr0+1          ; tail
    ldx #$00
@s0: lda arena_grid,x
    beq @s0_nx
    lda #$01
    sta B3_VIS,x
    ldy ptr0+1
    txa
    sta B3_QUE,y
    inc ptr0+1
@s0_nx:
    inx
    cpx #$07
    bne @s0

@fl_lp:
    lda ptr0
    cmp ptr0+1
    beq @drop_unvis
    tax
    lda B3_QUE,x
    inc ptr0
    sta ptr1
    tax
    lda b3_idx_col,x
    sta ptr1+1
    beq @fr
    lda ptr1
    sec
    sbc #$01
    jsr b3_try_enq_any
@fr: lda ptr1+1
    cmp #$06
    bcs @fu
    lda ptr1
    clc
    adc #$01
    jsr b3_try_enq_any
@fu: lda ptr1
    cmp #$07
    bcc @fd
    sec
    sbc #$07
    jsr b3_try_enq_any
@fd: lda ptr1
    cmp #35
    bcs @fl_lp
    clc
    adc #$07
    jsr b3_try_enq_any
    jmp @fl_lp

@drop_unvis:
    ; Any non-empty orb with B3_VIS == 0 is FLOATING -> shatter for bonus damage!
    ldx #41
@du: lda arena_grid,x
    beq @du_nx
    lda B3_VIS,x
    bne @du_nx
    lda #$00
    sta arena_grid,x
    inc tmp2
@du_nx:
    dex
    bpl @du

    ; Deal 2x total_popped damage to MONOLITH-K!
    lda tmp2
    asl a
    jsr b3_damage_boss

    ; If board is completely cleared, spawn 2 fresh bonus rows so battle continues smoothly!
    ldx #41
@eb: lda arena_grid,x
    bne @has_orb
    dex
    bpl @eb
    lda boss_state
    cmp #$03
    beq @has_orb
    jsr b3_spawn_fresh_row
@has_orb:
    pla
    sta tmp1
    pla
    sta tmp0
    sec
    rts

; Enqueue neighbor A if unvisited AND matches color tmp4
b3_try_enq_match:
    tax
    lda B3_VIS,x
    bne @no
    lda arena_grid,x
    cmp tmp4
    bne @no
    lda #$01
    sta B3_VIS,x
    ldy ptr0+1
    txa
    sta B3_QUE,y
    inc ptr0+1
@no:
    rts

; Enqueue neighbor A if unvisited AND non-empty (for ceiling anchor check)
b3_try_enq_any:
    tax
    lda B3_VIS,x
    bne @no
    lda arena_grid,x
    beq @no
    lda #$01
    sta B3_VIS,x
    ldy ptr0+1
    txa
    sta B3_QUE,y
    inc ptr0+1
@no:
    rts

; Crack any orthogonally adjacent Obsidian Stone (type 4) around popped cell X
b3_crack_adj_stone:
    stx ptr1
    lda b3_idx_col,x
    sta ptr1+1
    beq @sr
    lda ptr1
    sec
    sbc #$01
    jsr b3_crack_one
@sr: lda ptr1+1
    cmp #$06
    bcs @su
    lda ptr1
    clc
    adc #$01
    jsr b3_crack_one
@su: lda ptr1
    cmp #$07
    bcc @sd
    sec
    sbc #$07
    jsr b3_crack_one
@sd: lda ptr1
    cmp #35
    bcs @done
    clc
    adc #$07
    jmp b3_crack_one
@done:
    rts

b3_crack_one:
    tax
    lda arena_grid,x
    cmp #$04
    bne @no
    lda #$00
    sta arena_grid,x
    inc tmp2
@no:
    rts

; 42-entry col & row lookup tables for fast 7x6 BFS!
b3_idx_col:
    .byte 0,1,2,3,4,5,6, 0,1,2,3,4,5,6, 0,1,2,3,4,5,6
    .byte 0,1,2,3,4,5,6, 0,1,2,3,4,5,6, 0,1,2,3,4,5,6
b3_idx_row:
    .byte 0,0,0,0,0,0,0, 1,1,1,1,1,1,1, 2,2,2,2,2,2,2
    .byte 3,3,3,3,3,3,3, 4,4,4,4,4,4,4, 5,5,5,5,5,5,5

; ---------------------------------------------------------------------
; MONOLITH-K SEISMIC CEILING DROP (shifts all rows down 1 + spawns fresh top row!)
; ---------------------------------------------------------------------
b3_ceiling_drop:
    ; Check if Row 5 (indices 35..41) already has any orb -> pressure crush hits Kael!
    ldx #35
@ck: lda arena_grid,x
    bne @crush
    inx
    cpx #42
    bne @ck
    jmp @shift

@crush:
    lda pl_invuln
    bne @clr_bot
    lda #40
    sta pl_invuln
    lda #$01
    sta hud_dirty
    dec pl_hp
    bne @clr_bot
    jmp boss_finish_defeat
@clr_bot:
    ; Blast away bottom 2 rows (28..41) so Kael gets fair breathing room!
    ldx #41
    lda #$00
@cb: sta arena_grid,x
    dex
    cpx #27
    bne @cb

@shift:
    ; Shift rows 4..0 down to rows 5..1 (copy index 34..0 -> 41..7)
    ldx #34
@sh: lda arena_grid,x
    sta arena_grid+7,x
    dex
    bpl @sh
    jsr b3_spawn_fresh_row
    lda #SFX_DASH
    jsr call_audio_play_sfx
    jsr ppu_off
    jsr b3_redraw_board_direct
    jmp ppu_on

; Populate Row 0 (indices 0..6) with paired colors (and 1 Obsidian Stone in Phase 3!)
b3_spawn_fresh_row:
    ldx #$00
@lp:
    lda rng_lo
    clc
    adc frame_lo
    adc b3_row_seed,x
    and #$03
    bne @ok
    lda #$01
@ok:
    sta arena_grid,x
    inx
    cpx #$07
    bne @lp
    lda boss_phase
    cmp #$02
    bcc @done
    ; Phase 3: embed 1 Obsidian Stone orb at col 3!
    lda #$04
    sta arena_grid+3
@done:
    rts

b3_row_seed: .byte 1, 1, 2, 2, 3, 3, 1

b3_damage_boss:
    sta tmp0
    lda #12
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

; ---------------------------------------------------------------------
; HUD UPDATE (Kael HP, Boss HP, Phase, Drop Countdown)
; ---------------------------------------------------------------------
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
    jsr vram_queue_byte

    ; Update DRP:N digit at $2305!
    lda dan_x+0
    clc
    adc #'0'
    ldx #$23
    ldy #$05
    jmp vram_queue_byte

; ---------------------------------------------------------------------
; SPRITE RENDERING (Monolith-K Eyes, Aim Trajectory Dots, Loaded/Flying/Next Orbs, Kael!)
; ---------------------------------------------------------------------
b3_draw_sprites:
    ; 1. Monolith-K Blazing Furnace Eyes (left x=96, right x=128, y=48)
    lda #96
    sta tmp0
    lda #48
    sta tmp1
    lda #$0C
    sta tmp2
    lda #$01
    ldy boss_hit_fl
    beq @e1
    lda #$00            ; bright red hit-flash!
@e1: sta tmp3
    jsr oam_push_16x16
    lda #128
    sta tmp0
    lda #48
    sta tmp1
    lda #$0C
    sta tmp2
    jsr oam_push_16x16

    ; 2. Live 3-Dot Aiming Sightline (with real wall-bounce preview!)
    lda #116            ; start X (center of 16x16 orb at 112 -> +4)
    sta ptr1
    lda #184            ; start Y
    sta ptr1+1
    ldx b_var0
    lda b3_dx_tbl,x
    sta ptr2            ; sim_dx
    lda b3_dy_tbl,x
    sta ptr2+1          ; sim_dy
    ldx #$04            ; 4 guide dots spaced 8 steps apart!
@aim_lp:
    txa
    pha
    ldy #$06
@step_d:
    lda ptr1
    clc
    adc ptr2
    sta ptr1
    cmp #68
    bcs @dr_rw
    lda #68
    sta ptr1
    lda #$00
    sec
    sbc ptr2
    sta ptr2
    jmp @dr_y
@dr_rw:
    cmp #164
    bcc @dr_y
    lda #164
    sta ptr1
    lda #$00
    sec
    sbc ptr2
    sta ptr2
@dr_y:
    lda ptr1+1
    clc
    adc ptr2+1
    sta ptr1+1
    dey
    bne @step_d
    ; Draw guide dot if below ceiling
    lda ptr1+1
    cmp #80
    bcc @sk_dot
    lda ptr1
    sta tmp0
    lda ptr1+1
    sta tmp1
    lda #$1E            ; bright aiming diamond dot!
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push
@sk_dot:
    pla
    tax
    dex
    bne @aim_lp

    ; 3. Active Orb (in flight OR sitting in launcher muzzle!)
    lda b_var3
    bne @dr_fly
    lda #112
    sta tmp0
    lda #191
    sta tmp1
    jmp @dr_cur
@dr_fly:
    lda b_var4
    sta tmp0
    lda b_var5
    sec
    sbc #$01
    sta tmp1
@dr_cur:
    ldx b_var1
    lda b3_orb_spr_tile,x
    sta tmp2
    lda b3_orb_spr_pal,x
    sta tmp3
    jsr oam_push_16x16

    ; 4. NEXT Orb preview cleanly beside right crucible wall (X=204, Y=191)
    lda #204
    sta tmp0
    lda #191
    sta tmp1
    ldx b_var2
    lda b3_orb_spr_tile,x
    sta tmp2
    lda b3_orb_spr_pal,x
    sta tmp3
    jsr oam_push_16x16

    ; 5. Kael operating the Prism Launcher (left of muzzle at X=92, Y=192)
    lda pl_invuln
    and #$04
    bne @sk_k
    lda #92
    sta tmp0
    lda #192
    sta tmp1
    lda #$00
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push_16x16
@sk_k:

    ; 6. Pop Shatter Burst FX!
    lda dan_x+2
    beq @done_spr
    lda dan_x+3
    sta tmp0
    lda dan_y+3
    sta tmp1
    lda #$30            ; explosion burst tile!
    sta tmp2
    lda #$01
    sta tmp3
    jsr oam_push
    lda tmp0
    clc
    adc #$08
    sta tmp0
    lda #$31
    sta tmp2
    jsr oam_push
@done_spr:
    rts
