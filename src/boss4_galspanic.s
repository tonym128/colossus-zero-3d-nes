; =====================================================================
; COLOSSUS ZERO — BOSS 4: CHITIN-VEIL (BANK11 @ $8000)
; Gals Panic / Qix Territory Slicing on a Living Kaiju! — Skate Punk
; Climb safe Bone-Rib borders, hold [B] to carve closed loops across
; Chitin-Veil's silk carapace & rip away 75% to shatter its Heart!
; =====================================================================

.segment "BANK11"

; Playable Territory Grid: 16 cols (cols 8..23 -> x=64..191) x 12 rows (rows 8..19 -> y=64..159)
; Stored in arena_grid[0..191] (row*16 + col):
;   0 = Uncut Armored Silk Veil ($70)
;   1 = Safe Border / Claimed Exposed Moth Anatomy ($72 / $73)
;   2 = Active Kael Cut-Line Trail ($71)
;   3 = Temporary Flood-Fill Visited (Qix side)
; ZP vars: b_var0=kx(0..15), b_var1=ky(0..11), b_var2=cutting(0/1),
;          b_var3=qix_x, b_var4=qix_y, b_var5=qix_dx, b_var6=qix_dy, b_var7=claimed_cnt

b4_init:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr boss_load_shared_chr

    ldy #$00
@pl: lda b4_pals,y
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
    lda #<b4_hud1
    sta ptr0
    lda #>b4_hud1
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #<b4_hud2
    sta ptr0
    lda #>b4_hud2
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

    ; Initialize 16x12 Grid: Outer perimeter = 1 (Safe Bone-Rib), Interior 14x10 = 0 (Silk Veil!)
    ldy #$00
@ig:
    tya
    and #$0F
    beq @is_b
    cmp #15
    beq @is_b
    tya
    lsr a
    lsr a
    lsr a
    lsr a
    beq @is_b
    cmp #11
    beq @is_b
    lda #$00
    jmp @st_g
@is_b:
    lda #$01
@st_g:
    sta arena_grid,y
    iny
    cpy #192
    bne @ig

    jsr b4_redraw_grid_direct

    lda #140            ; 140 interior silk tiles total -> clear ~105 (75%) to kill Chitin-Veil!
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    sta b_var0          ; Kael starts on safe top-left border (0,0)
    sta b_var1
    sta b_var2          ; not cutting
    sta b_var7          ; 0 interior tiles claimed yet
    sta pl_invuln
    sta scroll_x
    sta scroll_y
    ; Stinger-Qix patrols interior!
    lda #128
    sta b_var3
    lda #104
    sta b_var4
    lda #$01
    sta b_var5
    sta b_var6
    ; Perimeter Silk-Spark (active in Phase 2+)
    lda #$00
    sta dan_x+0
    sta dan_y+0

    lda max_pilot_hp
    bne @ho
    lda #$06
@ho: sta pl_hp
    lda #$01
    sta hud_dirty

    lda #SONG_SKATEPUNK
    jsr call_audio_play_song
    jmp ppu_on

b4_pals:
    .byte $0F,$04,$24,$30,  $0F,$09,$2A,$30,  $0F,$03,$14,$30,  $0F,$0C,$2C,$30
    .byte $0F,$01,$21,$30,  $0F,$04,$24,$30,  $0F,$06,$16,$30,  $0F,$0C,$27,$30

b4_hud1: .byte "KAEL:       CHITIN-VEIL:      ", 0
b4_hud2: .byte "PH:1 HOLD B+DPAD SLICE VEIL!  ", 0

; Direct redraw entire 16x12 territory grid (rows 8..19, cols 8..23)
b4_redraw_grid_direct:
    ldx #$00            ; row 0..11
@r_lp:
    txa
    pha
    clc
    adc #$08            ; screen row 8..19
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
    adc #$08            ; col 8
    sta ptr1
    lda ptr1+1
    adc #$20
    sta ptr1+1
    lda PPUSTATUS
    lda ptr1+1
    sta PPUADDR
    lda ptr1
    sta PPUADDR

    pla
    tax
    pha
    txa
    asl a
    asl a
    asl a
    asl a
    tay                 ; grid index = row*16
    ldx #16
@c_lp:
    lda arena_grid,y
    beq @t_silk
    cmp #$02
    beq @t_cut
    ; Safe border vs Exposed Moth Anatomy!
    tya
    and #$0F
    beq @t_bone
    cmp #15
    beq @t_bone
    tya
    lsr a
    lsr a
    lsr a
    lsr a
    beq @t_bone
    cmp #11
    beq @t_bone
    lda #$72            ; Exposed pulsing Moth Wing Anatomy!
    jmp @wr
@t_bone: lda #$73       ; Safe Bone-Rib Border
    jmp @wr
@t_silk: lda #$70       ; Uncut Silk Carapace Veil
    jmp @wr
@t_cut:  lda #$71       ; Active Glowing Cut-Line
@wr: sta PPUDATA
    iny
    dex
    bne @c_lp
    pla
    tax
    inx
    cpx #12
    bne @r_lp
    rts

; ---------------------------------------------------------------------
; BOSS 4 FRAME TICK (Gals Panic / Qix!)
; ---------------------------------------------------------------------
b4_tick:
    lda pl_invuln
    beq @ni
    dec pl_invuln
@ni:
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
    bne @dr_r
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
@dr_r:
    jmp b4_draw_sprites

@alive:
    ; Move Kael 1 grid cell every 4 frames (snappy arcade Qix feel!)
    lda frame_lo
    and #$03
    beq @can_mv
    jmp @mv_qix
@can_mv:

    lda b_var0
    sta tmp0
    lda b_var1
    sta tmp1
    lda pad1
    and #BTN_LEFT
    beq @mr
    lda tmp0
    bne @dl_ok
    jmp @mv_qix
@dl_ok:
    dec tmp0
    jmp @try_step
@mr: lda pad1
    and #BTN_RIGHT
    beq @mu
    lda tmp0
    cmp #15
    bcs @mv_qix
    inc tmp0
    jmp @try_step
@mu: lda pad1
    and #BTN_UP
    beq @md
    lda tmp1
    beq @mv_qix
    dec tmp1
    jmp @try_step
@md: lda pad1
    and #BTN_DOWN
    beq @mv_qix
    lda tmp1
    cmp #11
    bcs @mv_qix
    inc tmp1

@try_step:
    ; Target cell = tmp1*16 + tmp0
    lda tmp1
    asl a
    asl a
    asl a
    asl a
    ora tmp0
    tay
    lda arena_grid,y
    cmp #$02            ; can't cross own active cut-line!
    beq @mv_qix
    cmp #$00            ; Uncut Silk Veil?
    bne @step_safe
    ; Must hold B (or already be cutting) to slice into the Silk Veil!
    lda b_var2
    bne @do_cut
    lda pad1
    and #BTN_B
    beq @mv_qix
@do_cut:
    lda #$01
    sta b_var2          ; now actively carving!
    lda tmp0
    sta b_var0
    lda tmp1
    sta b_var1
    lda #$02
    sta arena_grid,y
    jsr b4_queue_cell_vram
    lda #SFX_BLIP
    jsr call_audio_play_sfx
    jmp @mv_qix

@step_safe:
    lda tmp0
    sta b_var0
    lda tmp1
    sta b_var1
    ; If we WERE cutting and just returned to a safe/claimed cell -> CLOSE LOOP & CLAIM TERRITORY!!
    lda b_var2
    beq @mv_qix
    lda #$00
    sta b_var2
    jsr b4_close_loop_claim

    ; --- Update Stinger-Qix bouncing inside uncut Silk Veil! ---
@mv_qix:
    lda frame_lo
    and #$01
    bne @chk_spark
    lda b_var3
    clc
    adc b_var5
    cmp #72
    bcc @bx_f
    cmp #176
    bcs @bx_f
    sta b_var3
    jmp @qy
@bx_f:
    lda b_var5
    eor #$FF
    clc
    adc #$01
    sta b_var5
@qy:
    lda b_var4
    clc
    adc b_var6
    cmp #72
    bcc @by_f
    cmp #144
    bcs @by_f
    sta b_var4
    jmp @chk_qix_cut
@by_f:
    lda b_var6
    eor #$FF
    clc
    adc #$01
    sta b_var6

@chk_qix_cut:
    ; Check if Stinger-Qix touched Kael's active Cut-Line (`2`)!
    lda b_var2
    beq @chk_spark
    lda b_var3
    sec
    sbc #64
    lsr a
    lsr a
    lsr a
    sta tmp0
    lda b_var4
    sec
    sbc #64
    lsr a
    lsr a
    lsr a
    asl a
    asl a
    asl a
    asl a
    ora tmp0
    tay
    lda arena_grid,y
    cmp #$02
    bne @chk_spark
    ; QIX SNAPPED KAEL'S CUT-LINE!!
    jsr b4_abort_cut_damage

@chk_spark:
    ; Phase 2+: Perimeter Silk-Spark patrols along top/bottom safe border!
    lda boss_phase
    beq @end_tick
    lda frame_lo
    and #$03
    bne @end_tick
    inc dan_x+0
    lda dan_x+0
    and #$0F
    sta dan_x+0
    cmp b_var0
    bne @end_tick
    lda b_var1
    bne @end_tick
    jsr b4_abort_cut_damage

@end_tick:
    jsr b4_update_hud
    jmp b4_draw_sprites

; Abort cut-line, hurt Kael (-1 HP), bounce back to safe border (0,0)
b4_abort_cut_damage:
    lda #$00
    sta b_var2
    sta b_var0
    sta b_var1
    ldy #191
@cl: lda arena_grid,y
    cmp #$02
    bne @cn
    lda #$00
    sta arena_grid,y
@cn: dey
    cpy #$FF
    bne @cl
    jsr ppu_off
    jsr b4_redraw_grid_direct
    jsr ppu_on
    lda pl_invuln
    bne @ret
    lda #40
    sta pl_invuln
    lda #$01
    sta hud_dirty
    dec pl_hp
    bne @ok
    jmp boss_finish_defeat
@ok: lda #SFX_DASH
    jmp call_audio_play_sfx
@ret:
    rts

; Close Cut-Line Loop -> Flood-fill from Stinger-Qix -> RIP AWAY all unreached Silk Veil!
b4_close_loop_claim:
    ; 1. Convert all Cut-Line cells (`2`) into Safe/Claimed (`1`)
    ldy #191
@c2: lda arena_grid,y
    cmp #$02
    bne @c2n
    lda #$01
    sta arena_grid,y
@c2n: dey
    cpy #$FF
    bne @c2

    ; 2. Seed Stinger-Qix cell as `3` (Qix-side uncut) if it's `0`
    lda b_var3
    sec
    sbc #64
    lsr a
    lsr a
    lsr a
    sta tmp0
    lda b_var4
    sec
    sbc #64
    lsr a
    lsr a
    lsr a
    asl a
    asl a
    asl a
    asl a
    ora tmp0
    tay
    lda arena_grid,y
    bne @ff_done
    lda #$03
    sta arena_grid,y

    ; 3. Iterative multi-pass flood-fill (`0` touching `3` becomes `3`) — 14 passes covers full 16x12!
    lda #14
    sta tmp3
@ff_pass:
    ldy #17
@ff_lp:
    lda arena_grid,y
    bne @ff_nx
    ; Check 4 neighbors for `3`
    lda arena_grid-1,y
    cmp #$03
    beq @mk3
    lda arena_grid+1,y
    cmp #$03
    beq @mk3
    lda arena_grid-16,y
    cmp #$03
    beq @mk3
    lda arena_grid+16,y
    cmp #$03
    bne @ff_nx
@mk3:
    lda #$03
    sta arena_grid,y
@ff_nx:
    iny
    cpy #175
    bne @ff_lp
    dec tmp3
    bne @ff_pass

@ff_done:
    ; 4. Any remaining `0` is ENCLOSED -> CLAIM IT (`1`)! Restore `3` -> `0`! Count remaining uncut `0`!
    lda #$00
    sta tmp4            ; remaining uncut count
    ldy #191
@fin_lp:
    lda arena_grid,y
    beq @claim_it
    cmp #$03
    bne @fn_nx
    lda #$00
    sta arena_grid,y
    inc tmp4
    jmp @fn_nx
@claim_it:
    lda #$01
    sta arena_grid,y
@fn_nx:
    dey
    cpy #$FF
    bne @fin_lp

    ; Update Chitin-Veil HP = remaining uncut silk (victory when <= 36 left = >75% sliced!)
    lda tmp4
    sta boss_hp
    lda #12
    sta boss_hit_fl
    lda #$01
    sta hud_dirty
    jsr ppu_off
    jsr b4_redraw_grid_direct
    jsr ppu_on

    lda boss_hp
    cmp #38             ; > 73% of Chitin-Veil sliced away -> VICTORY!
    bcc @b4_win
    cmp #75
    bcc @b4_p2
    cmp #108
    bcc @b4_p1
    lda #$00
    jmp @b4_sp
@b4_p1: lda #$01
    jmp @b4_sp
@b4_p2: lda #$02
@b4_sp: sta boss_phase
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

@b4_win:
    lda #$00
    sta boss_hp
    lda #$03
    sta boss_state
    lda #75
    sta boss_tmr
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

; Queue single cell Y to VRAM
b4_queue_cell_vram:
    tya
    and #$0F
    clc
    adc #$08
    sta tmp4            ; screen col
    tya
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc #$08            ; screen row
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
    adc tmp4
    tay
    lda ptr1+1
    adc #$20
    tax
    lda #$71            ; glowing cut-line tile!
    jmp vram_queue_byte

b4_update_hud:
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

    ; Boss bar: boss_hp (0..140) -> divide by 16 -> 0..8 pips!
    lda boss_hp
    lsr a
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

b4_draw_sprites:
    ; 1. Kael on the Silk Carapace
    lda b_var0
    asl a
    asl a
    asl a
    clc
    adc #60
    sta tmp0
    lda b_var1
    asl a
    asl a
    asl a
    clc
    adc #56
    sta tmp1
    lda #$00
    sta tmp2
    lda #$00
    ldy b_var2
    beq @kp_ok
    lda #$03            ; glowing Thermal Shear active!
@kp_ok:
    sta tmp3
    jsr oam_push_16x16

    ; 2. Stinger-Qix Moth Stalker patrolling uncut veil!
    lda b_var3
    sta tmp0
    lda b_var4
    sta tmp1
    lda #$10            ; 16x16 Stinger-Qix!
    sta tmp2
    lda #$01
    ldy boss_hit_fl
    beq @qp
    lda #$02
@qp: sta tmp3
    jsr oam_push_16x16

    ; 3. Phase 2+ Perimeter Silk-Spark (Sparx!)
    lda boss_phase
    beq @done
    lda dan_x+0
    asl a
    asl a
    asl a
    clc
    adc #64
    sta tmp0
    lda #64
    sta tmp1
    lda #$1F            ; Silk-Spark!
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push
@done:
    rts
