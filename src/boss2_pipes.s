; =====================================================================
; COLOSSUS ZERO — BOSS 2: HYDRO-LITH (BANK09 @ $8000)
; Live Pipes Puzzle Under Fire (Pipe Dream!) — Acid Techno
; Flush-Connected 5x4 2x2-Metatile Steam-Pipe Matrix!
; Connect IN> (top-left) to >GILL (bottom-right) with [B], then [A] STEAM!
; =====================================================================

.segment "BANK09"

; Pipe types in arena_grid[0..19] (5 cols x 4 rows):
;   0 = Straight H (L<->R)  mask $05
;   1 = Straight V (U<->D)  mask $0A
;   2 = Elbow DR   (R<->D)  mask $03
;   3 = Elbow DL   (L<->D)  mask $06
;   4 = Elbow UL   (L<->U)  mask $0C
;   5 = Elbow UR   (R<->U)  mask $09
;   6 = Cross (+)  (ALL)    mask $0F
;   bit 7 ($80) = BARNACLE LOCKED! (Press B once to blast barnacle off!)
; Ports: R=$01, D=$02, L=$04, U=$08
;
; Board placement: 5x4 cells, each cell is 2x2 tiles (16x16px), FLUSH edge-to-edge!
;   Cols: 6..15 (col = 6 + c*2)   Rows: 10..17 (row = 10 + r*2)
;   Boiler IN> at (col 4..5, row 10) -> enters (0,0) Left!
;   Gill >GILL at (col 16..21, row 16) -> exits (4,3) Right straight into Hydro-Lith's shell!

B2_MAX_HP = 36

b2_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr

    ldy #$00
@pl: lda b2_pals,y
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
    lda #<b2_hud1
    sta ptr0
    lda #>b2_hud1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #<b2_hud2
    sta ptr0
    lda #>b2_hud2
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

    ; Clear labels: "IN>" above Boiler (row 8, col 4) and "GILL>" above Nozzle (row 14, col 17)
    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$04
    sta PPUADDR
    lda #<b2_lbl_in
    sta ptr0
    lda #>b2_lbl_in
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$D1
    sta PPUADDR
    lda #<b2_lbl_out
    sta ptr0
    lda #>b2_lbl_out
    sta ptr0+1
    jsr ppu_write_str

    ; Draw Colossal HYDRO-LITH Armored Shell filling Right Side (cols 22..31, rows 6..23)
    ldy #$06
@sh_r:
    tya
    pha
    jsr b2_set_row_addr_22
    ldx #10
    lda #$6F
@sh_c: sta PPUDATA
    dex
    bne @sh_c
    pla
    tay
    iny
    cpy #24
    bne @sh_r

    ; Draw Boiler Intake (row 10, cols 4..5 -> $2144) feeding directly into (0,0) Left!
    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$44
    sta PPUADDR
    lda #$69            ; Boiler Tank
    sta PPUDATA
    lda #$62            ; Horizontal feed pipe flush into col 6!
    sta PPUDATA

    ; Draw Gill Conduit (row 16, cols 16..21 -> $2210) running flush from (4,3) Right into Shell!
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$10
    sta PPUADDR
    lda #$62
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    lda #$69            ; Gill Injection Nozzle bolted onto Hydro-Lith's shell!
    sta PPUDATA

    ; Draw Steel Catwalk below pipe board (row 20, cols 2..20) & Flooded Water (rows 25..27)
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$82
    sta PPUADDR
    lda #$61
    ldx #19
@cw: sta PPUDATA
    dex
    bne @cw

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$20
    sta PPUADDR
    lda #$6B
    ldx #96
@wa: sta PPUDATA
    dex
    bne @wa

    ; Reset boss state BEFORE setting up pipes so Phase 1 starts with ZERO barnacle locks!
    lda #B2_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    sta b_var0          ; cursor col (0..4)
    sta b_var1          ; cursor row (0..3)
    sta b_var2          ; steam blast fx timer
    sta b_var3          ; acid shot timer
    sta pl_invuln
    sta scroll_x
    sta scroll_y

    ; Setup & draw flush-connected 5x4 Pipe Board + crisp color attributes!
    jsr b2_setup_pipes
    jsr b2_draw_all_pipes_direct
    jsr b2_write_attrs
    lda max_pilot_hp
    bne @hp_ok
    lda #$06
@hp_ok: sta pl_hp
    lda #$01
    sta hud_dirty

    ldx #$03
    lda #$00
@cl: sta dan_act,x
    dex
    bpl @cl

    lda #SONG_ACIDTECHNO
    jsr call_audio_play_song
    jmp ppu_on

b2_pals:
    .byte $0F,$0C,$2C,$30,  $0F,$01,$1C,$30,  $0F,$09,$2A,$30,  $0F,$05,$16,$30
    .byte $0F,$01,$21,$30,  $0F,$09,$2A,$30,  $0F,$06,$16,$30,  $0F,$0C,$27,$30

b2_hud1:    .byte "KAEL:       HYDRO-LITH:       ", 0
b2_hud2:    .byte "PH:1 LINK IN>GILL B:ROT A:FIRE", 0
b2_lbl_in:  .byte "IN>", 0
b2_lbl_out: .byte "GILL>", 0

; Write 64-byte attribute table ($23C0..$23FF) for distinct Boiler/Pipes/Shell/Ocean colors:
;   pal 0 = Cyan/White (HUD + Pipe Matrix + Catwalk)
;   pal 1 = Ocean Blue (Flood water rows 24..27 -> attr row 6)
;   pal 2 = Bio-Green  (Hydro-Lith Colossal Shell cols 22..31, rows 6..23)
;   pal 3 = Hot Red    (Boiler IN> & Gill> Nozzle)
b2_write_attrs:
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    ldx #$00
@lp:
    lda b2_attr_tbl,x
    sta PPUDATA
    inx
    cpx #64
    bne @lp
    rts

; Each attr byte = (TL<<0)|(TR<<2)|(BL<<4)|(BR<<6), 8x8 super-tiles (32x32px each):
;   ax=0: cols 0..3   ax=1: cols 4..7   ax=2: cols 8..11  ax=3: cols 12..15
;   ax=4: cols 16..19 ax=5: cols 20..23 ax=6: cols 24..27 ax=7: cols 28..31
;   ay=0: rows 0..3   ay=1: rows 4..7   ay=2: rows 8..11  ay=3: rows 12..15
;   ay=4: rows 16..19 ay=5: rows 20..23 ay=6: rows 24..27 ay=7: rows 28..29
b2_attr_tbl:
    .byte $00,$00,$00,$00,$00,$00,$00,$00   ; ay=0 (HUD rows 0..3)
    .byte $00,$00,$00,$00,$00,$80,$A0,$A0   ; ay=1 (rows 4..7: shell starts row 6, col 22 -> ax=5 BR, ax=6..7 BL/BR)
    .byte $00,$3F,$00,$00,$00,$88,$AA,$AA   ; ay=2 (rows 8..11: ax=1 TL/TR/BL = IN> + Boiler pal 3, BR=(0,0) pal 0; shell pal 2)
    .byte $00,$00,$00,$00,$F0,$B8,$AA,$AA   ; ay=3 (rows 12..15: ax=4 BL/BR + ax=5 BL = GILL> label pal 3; shell pal 2)
    .byte $00,$00,$00,$00,$0F,$8B,$AA,$AA   ; ay=4 (rows 16..19: ax=4 TL/TR + ax=5 TL = Gill nozzle pal 3; shell pal 2)
    .byte $00,$00,$00,$00,$00,$88,$AA,$AA   ; ay=5 (rows 20..23: catwalk pal 0; shell pal 2)
    .byte $55,$55,$55,$55,$55,$55,$55,$55   ; ay=6 (rows 24..27: ocean waves pal 1!)
    .byte $55,$55,$55,$55,$55,$55,$55,$55   ; ay=7 (rows 28..29: ocean waves pal 1!)

; Set PPUADDR to (row Y, col 22)
b2_set_row_addr_22:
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
    adc #22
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

; Setup intuitive, crystal-clear solvable 5x4 pipe puzzle!
; Clear staircase path: (0,0)H -> (1,0)DL -> (1,1)UR -> (2,1)DL -> (2,2)UR -> (3,2)DL -> (3,3)UR -> (4,3)H
; Starts with 4 misaligned joints so you visually see the broken line and snap it shut!
b2_setup_pipes:
    ldx #$00
@lp:
    lda b2_init_grid,x
    sta arena_grid,x
    inx
    cpx #20
    bne @lp
    lda boss_phase
    beq @done
    ; Phase 2+: barnacle locks on (1,1) & (3,2)
    lda arena_grid+6
    ora #$80
    sta arena_grid+6
    lda arena_grid+13
    ora #$80
    sta arena_grid+13
@done:
    rts

b2_init_grid:
    .byte 1, 3, 0, 2, 1   ; row 0: (0,0)V->1 tap H;  (1,0)DL aligned!
    .byte 1, 4, 3, 0, 1   ; row 1: (1,1)UL->1 tap UR; (2,1)DL aligned!
    .byte 0, 1, 3, 3, 1   ; row 2: (2,2)DL->2 taps UR;(3,2)DL aligned!
    .byte 5, 0, 0, 5, 1   ; row 3: (3,3)UR aligned;   (4,3)V->1 tap H!

; 2x2 Metatile lookup tables for each pipe type 0..6 (TL, TR, BL, BR)!
;   TL = junction tile (col 0, row 0) -> aligns flush with Left & Up neighbors!
;   TR = horizontal right connector ($62 if Right port open, else $20)
;   BL = vertical down connector    ($63 if Down port open, else $20)
;   BR = always empty $20 (keeps grid super clean & readable!)
pipe_rot_next: .byte 1, 0, 3, 4, 5, 2, 6
pipe_mask_tbl: .byte $05, $0A, $03, $06, $0C, $09, $0F
pipe_tl_tbl:   .byte $62, $63, $64, $65, $67, $66, $68
pipe_tr_tbl:   .byte $62, $20, $62, $20, $20, $62, $62
pipe_bl_tbl:   .byte $20, $63, $63, $63, $20, $20, $63

; Direct draw all 20 cells (PPU off) as true flush 2x2 connected pipe metatiles!
b2_draw_all_pipes_direct:
    ldy #$00
@lp:
    tya
    pha
    jsr b2_cell_ppu_addr        ; ptr1 = top-left PPU addr (row = 10+r*2, col = 6+c*2)
    pla
    tay
    pha
    lda arena_grid,y
    bmi @barn
    tax
    ; Top row: TL, TR
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR
    lda pipe_tl_tbl,x
    sta PPUDATA
    lda pipe_tr_tbl,x
    sta PPUDATA
    ; Bottom row (ptr1 + 32): BL, BR($20)
    lda ptr1
    clc
    adc #32
    sta ptr1
    bcc @b1
    inc ptr1+1
@b1:
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR
    lda pipe_bl_tbl,x
    sta PPUDATA
    lda #$20
    sta PPUDATA
    jmp @nx
@barn:
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR
    lda #$6A
    sta PPUDATA
    sta PPUDATA
    lda ptr1
    clc
    adc #32
    sta ptr1
    bcc @b2
    inc ptr1+1
@b2:
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR
    lda #$6A
    sta PPUDATA
    sta PPUDATA
@nx:
    pla
    tay
    iny
    cpy #20
    beq @done_dr
    jmp @lp
@done_dr:
    rts

; Compute top-left PPU address of cell Y (0..19) into ptr1:
;   col = 6 + (Y % 5) * 2
;   row = 10 + (Y / 5) * 2 -> row bases: r0=$2140, r1=$2180, r2=$21C0, r3=$2200!
b2_cell_ppu_addr:
    tya
    ldx #$00
@d5: cmp #$05
    bcc @d5_ok
    sec
    sbc #$05
    inx
    jmp @d5
@d5_ok:
    asl a               ; c * 2
    clc
    adc #$06            ; col = 6 + c*2
    sta tmp0
    lda b2_row_hi,x
    sta ptr1+1
    lda b2_row_lo,x
    clc
    adc tmp0
    sta ptr1
    bcc @ok
    inc ptr1+1
@ok:
    rts

b2_row_hi: .byte $21, $21, $21, $22
b2_row_lo: .byte $40, $80, $C0, $00

; ---------------------------------------------------------------------
; BOSS 2 FRAME TICK
; ---------------------------------------------------------------------
b2_tick:
    lda pl_invuln
    beq @ni
    dec pl_invuln
@ni:
    lda boss_hit_fl
    beq @nh
    dec boss_hit_fl
@nh:
    lda b_var2
    beq @ns
    dec b_var2
@ns:

    lda boss_state
    cmp #$03
    bne @alive
    dec boss_tmr
    bne @d_spr
    jmp boss_finish_victory
@d_spr:
    lda boss_tmr
    and #$07
    bne @d_dr
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
@d_dr:
    jmp b2_draw_sprites

@alive:
    ; D-Pad moves pipe selector cursor cleanly across the 5x4 board!
    lda pad1_new
    and #BTN_LEFT
    beq @cr
    lda b_var0
    beq @cu
    dec b_var0
    lda #SFX_MOVE
    jsr call_audio_play_sfx
    jmp @cu
@cr:
    lda pad1_new
    and #BTN_RIGHT
    beq @cu
    lda b_var0
    cmp #$04
    bcs @cu
    inc b_var0
    lda #SFX_MOVE
    jsr call_audio_play_sfx
@cu:
    lda pad1_new
    and #BTN_UP
    beq @cd
    lda b_var1
    beq @cb
    dec b_var1
    lda #SFX_MOVE
    jsr call_audio_play_sfx
    jmp @cb
@cd:
    lda pad1_new
    and #BTN_DOWN
    beq @cb
    lda b_var1
    cmp #$03
    bcs @cb
    inc b_var1
    lda #SFX_MOVE
    jsr call_audio_play_sfx

    ; B button: Rotate selected pipe 90° (or clear Barnacle, OR fire at Scalded Eye!)
@cb:
    lda pad1_new
    and #BTN_B
    beq @ca
    lda boss_state
    cmp #$01            ; Eye Scalded Wide Open -> rapid fire hits Eye!
    bne @do_rot
    lda #$0A
    sta b_var2          ; flash steam/plasma hit beam into Eye!
    lda #$02
    jsr b2_damage_boss
    jmp @ca

@do_rot:
    jsr b2_cur_idx
    tay
    lda arena_grid,y
    bpl @rot_norm
    and #$7F            ; blast barnacle lock off!
    sta arena_grid,y
    lda #SFX_SHOT
    jsr call_audio_play_sfx
    jmp @q_cell
@rot_norm:
    tax
    lda pipe_rot_next,x
    sta arena_grid,y
    lda #SFX_EJECT
    jsr call_audio_play_sfx
@q_cell:
    jsr b2_queue_cell_vram
    ; Auto-check! If rotating just completed a valid IN->GILL pipeline, blast steam automatically!
    jsr b2_trace_steam
    bcs @steam_hit

    ; A button: Manual Boiler Steam Blast!
@ca:
    lda pad1_new
    and #BTN_A
    beq @chk_open
    lda boss_state
    bne @chk_open
    jsr b2_trace_steam
    bcc @steam_fail
@steam_hit:
    lda #28
    sta b_var2
    lda #$01            ; Eye Core blown WIDE OPEN for 130 frames!
    sta boss_state
    lda #130
    sta boss_tmr
    lda #12             ; Massive -12 Steam Scald damage!
    jsr b2_damage_boss
    jmp @chk_open
@steam_fail:
    lda #SFX_BLIP
    jsr call_audio_play_sfx

@chk_open:
    lda boss_state
    cmp #$01
    bne @hazards
    dec boss_tmr
    bne @hazards
    lda #$00
    sta boss_state
    jsr b2_scramble_some

@hazards:
    ; Hydro-Lith lobs Acid Globules across the pipe rows!
    inc b_var3
    lda #58
    sec
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    sbc boss_phase
    cmp b_var3
    bcs @upd_haz
    lda #$00
    sta b_var3
    ldx #$00
@fh: lda dan_act,x
    beq @sh
    inx
    cpx #$04
    bne @fh
    jmp @upd_haz
@sh:
    lda #$01
    sta dan_act,x
    lda #176
    sta dan_x,x
    lda rng_lo
    and #$03
    tay
    lda b2_cur_y_tbl,y
    sta dan_y,x
    lda #$FE
    sta dan_dx,x

@upd_haz:
    ldx #$00
@hl: lda dan_act,x
    beq @hn
    lda dan_x,x
    clc
    adc dan_dx,x
    sta dan_x,x
    cmp #36
    bcc @hk
    ; Check hit against Kael's cursor cell!
    ldy b_var0
    lda b2_cur_x_tbl,y
    sec
    sbc dan_x,x
    clc
    adc #$06
    cmp #14
    bcs @hn
    ldy b_var1
    lda b2_cur_y_tbl,y
    sec
    sbc dan_y,x
    clc
    adc #$06
    cmp #14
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
    lda #SFX_DASH
    jsr call_audio_play_sfx
    jmp @hn
@hk: lda #$00
    sta dan_act,x
@hn: inx
    cpx #$04
    bne @hl

    jsr b2_update_hud
    jmp b2_draw_sprites

b2_cur_idx:
    lda b_var1
    asl a
    asl a
    clc
    adc b_var1
    clc
    adc b_var0
    rts

; Queue all 4 tiles (TL, TR, BL, BR) of pipe cell Y into vram_buf!
b2_queue_cell_vram:
    tya
    pha
    jsr b2_cell_ppu_addr        ; ptr1 = top-left PPU addr
    pla
    tay
    lda arena_grid,y
    bmi @qb
    tax
    ; Top-left (save pipe type X in ptr2 — vram_queue_byte clobbers tmp2..tmp4!)
    stx ptr2
    lda pipe_tl_tbl,x
    ldx ptr1+1
    ldy ptr1
    jsr vram_queue_byte
    ; Top-right
    ldx ptr2
    lda pipe_tr_tbl,x
    ldx ptr1+1
    ldy ptr1
    iny
    jsr vram_queue_byte
    ; Bottom-left (ptr1 + 32)
    lda ptr1
    clc
    adc #32
    sta ptr1
    bcc @qok
    inc ptr1+1
@qok:
    ldx ptr2
    lda pipe_bl_tbl,x
    ldx ptr1+1
    ldy ptr1
    jsr vram_queue_byte
    ; Bottom-right ($20)
    lda #$20
    ldx ptr1+1
    ldy ptr1
    iny
    jmp vram_queue_byte

@qb:
    lda #$6A
    ldx ptr1+1
    ldy ptr1
    jsr vram_queue_byte
    lda #$6A
    ldx ptr1+1
    ldy ptr1
    iny
    jsr vram_queue_byte
    lda ptr1
    clc
    adc #32
    sta ptr1
    bcc @qbok
    inc ptr1+1
@qbok:
    lda #$6A
    ldx ptr1+1
    ldy ptr1
    jsr vram_queue_byte
    lda #$6A
    ldx ptr1+1
    ldy ptr1
    iny
    jmp vram_queue_byte

; Real-time Pipe Path Tracer from Intake (0,0) Left -> Nozzle (4,3) Right!
b2_trace_steam:
    lda #$00
    sta tmp0
    sta tmp1
    lda #$04            ; came_from Left
    sta tmp2
    lda #22
    sta tmp3
@step:
    lda tmp1
    asl a
    asl a
    clc
    adc tmp1
    clc
    adc tmp0
    tay
    lda arena_grid,y
    bmi @fail
    tax
    lda pipe_mask_tbl,x
    sta ptr2
    and tmp2
    beq @fail

    lda tmp0
    cmp #$04
    bne @pick_exit
    lda tmp1
    cmp #$03
    bne @pick_exit
    lda ptr2
    and #$01
    beq @pick_exit
    sec
    rts

@pick_exit:
    lda ptr2
    cmp #$0F
    bne @two_port
    lda tmp2
    cmp #$04
    beq @go_r
    cmp #$08
    beq @go_d
    cmp #$01
    beq @go_l
    jmp @go_u
@two_port:
    eor tmp2
    cmp #$01
    beq @go_r
    cmp #$02
    beq @go_d
    cmp #$04
    beq @go_l
    cmp #$08
    beq @go_u
    jmp @fail

@go_r:
    inc tmp0
    lda tmp0
    cmp #$05
    bcs @fail
    lda #$04
    jmp @adv
@go_l:
    dec tmp0
    bmi @fail
    lda #$01
    jmp @adv
@go_d:
    inc tmp1
    lda tmp1
    cmp #$04
    bcs @fail
    lda #$08
    jmp @adv
@go_u:
    dec tmp1
    bmi @fail
    lda #$02
@adv:
    sta tmp2
    dec tmp3
    beq @fail
    jmp @step
@fail:
    clc
    rts

b2_scramble_some:
    ; Scramble 2 valves + lock 1 Barnacle cleanly for next phase!
    ldy #$00
    lda #$01
    sta arena_grid+0
    jsr b2_queue_cell_vram
    ldy #19
    lda #$01
    sta arena_grid+19
    jsr b2_queue_cell_vram
    ldy #$06
    lda arena_grid+6
    ora #$80
    sta arena_grid+6
    jmp b2_queue_cell_vram

b2_damage_boss:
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

b2_update_hud:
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

; Exact pixel centers of each flush 2x2 cell (NES OAM Y is drawn at Y+1 -> rows 10,12,14,16 = 79,95,111,127!)
b2_cur_x_tbl: .byte 48, 64, 80, 96, 112
b2_cur_y_tbl: .byte 79, 95, 111, 127

b2_draw_sprites:
    ; 1. Glowing Pipe Selector Bracket squarely framing the active pipe junction!
    ldy b_var0
    lda b2_cur_x_tbl,y
    sta tmp0
    ldy b_var1
    lda b2_cur_y_tbl,y
    sta tmp1
    lda #$21            ; Cursor Bracket
    sta tmp2
    lda #$03
    sta tmp3
    jsr oam_push

    ; Kael standing neatly on the steel catwalk below the pipe board (never obscures pipes!)
    lda pl_invuln
    and #$04
    bne @sk_k
    ldy b_var0
    lda b2_cur_x_tbl,y
    sec
    sbc #$04
    sta tmp0
    lda #144            ; standing cleanly on catwalk row 20!
    sta tmp1
    lda #$00
    sta tmp2
    lda #$00
    sta tmp3
    jsr oam_push_16x16
@sk_k:

    ; 2. Colossal HYDRO-LITH Bio-Eye Core (inside Nautilus Shell at x=200, y=116)
    lda #200
    sta tmp0
    lda #116
    sta tmp1
    lda #$0C
    sta tmp2
    lda #$01
    ldy boss_state
    cpy #$01
    bne @ey_p
    lda frame_lo
    and #$04
    beq @ey_w
    lda #$02
    jmp @ey_p
@ey_w: lda #$03
@ey_p:
    ldy boss_hit_fl
    beq @ey_go
    lda #$02
@ey_go: sta tmp3
    jsr oam_push_16x16

    ; Steam Surge Jet blasting straight out of Gill Nozzle into Shell!
    lda b_var2
    beq @dr_h
    lda #136
    sta tmp0
    lda #127
    sta tmp1
    lda #$2D
    sta tmp2
    lda #$03
    sta tmp3
    jsr oam_push
    lda #152
    sta tmp0
    jsr oam_push
    lda #168
    sta tmp0
    jsr oam_push

@dr_h:
    ldx #$00
@hl: lda dan_act,x
    beq @hn
    lda dan_x,x
    sta tmp0
    lda dan_y,x
    sta tmp1
    lda #$23
    sta tmp2
    lda #$01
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
