; =====================================================================
; COLOSSUS ZERO — BOSS 4: CHITIN-VEIL (BANK11 @ $8000)
; Cut the Loom Queen out of her own silk. Territory game on a 30x23 field:
;   Hold B and move to cut a line through the silk; reach cleared ground to
;   close it, and everything the queen is not inside falls away.
;   Clear 80% to win.
;   Her body never leaves the silk. If it touches Kael or the line while a
;   cut is open, Kael dies.
;   Sparks run the outer rim from 25% (a second one from 50%): 1 damage each.
; Art, portrait and tables come from tools/chitin_art.py.
; =====================================================================

.segment "BANK11"
.include "gen/chitin_tables.inc"

CV_GOAL   = 80              ; percent
CV_CELLS  = 588             ; 28 x 21 silk cells inside the rim
CV_TOP    = 40              ; screen Y of row 0
CV_LASTR  = 22
CV_LASTC  = 30
CV_HALF   = 11              ; queen's body is 23x23

; Field: 23 rows of 32 bytes in WRAM; the column is the screen column (1..30).
; 0 silk, 1 cleared or rim, 2 open cut, 3 (during a claim) silk the queen can reach
cv_grid   = view_wram_buf           ; $6200, page aligned
cv_queue  = view_wram_buf + $400
.assert <view_wram_buf = 0, error, "cv_grid must be page aligned"

cv        = arena_grid
kc        = cv + 0          ; Kael's cell
kr        = cv + 1
cv_kx     = cv + 2          ; Kael on screen (centre), glides to the cell
cv_ky     = cv + 3
cv_cut    = cv + 4          ; a cut is open
cv_step   = cv + 5
qx_l      = cv + 6          ; queen, 8.8 centre
qx        = cv + 7
qy_l      = cv + 8
qy        = cv + 9
q_dir     = cv + 10
q_tmr     = cv + 11
cv_left_l = cv + 12         ; silk cells left
cv_left_h = cv + 13
cv_pct    = cv + 14
cv_rev    = cv + 15         ; reveal sweep row ($FF = idle)
cv_again  = cv + 16         ; the field changed during a sweep
sp_pos    = cv + 17         ; rim sparks: position 0..101 (two)
cv_boomt  = cv + 19
cv_boomx  = cv + 20
cv_boomy  = cv + 21
cv_msg    = cv + 22
cv_msgd   = cv + 23
cv_shake  = cv + 24
cv_head   = cv + 25         ; flood queue
cv_tail   = cv + 27
cv_pat    = cv + 29
cv_nx     = cv + 30
cv_ny     = cv + 31
CV_VARS   = 32
CV_RIM    = 102             ; rim cells

ST_CUTTING = 0
ST_DYING   = 1
ST_WON     = 3

b4_init:
    lda #$00
    sta hud_split_en
    sta scroll_x
    sta scroll_y
    jsr ppu_off
    jsr clear_nametable
    jsr clear_nametable_1
    jsr boss_load_shared_chr
    ldx #$02
@chr:
    lda cv_chr_bg,x
    sta MMC5_CHR_SP1,x
    sta MMC5_CHR_BG1,x
    dex
    bpl @chr
    lda #CV_CHR_SPR
    sta MMC5_CHR_SP5
    ldx #15
@pal:
    lda cv_pals,x
    sta pal_buf,x
    lda cv_spr_pals,x
    sta pal_buf+16,x
    dex
    bpl @pal

    lda #$00
    ldx #CV_VARS-1
@cv:
    sta cv,x
    dex
    bpl @cv
    sta boss_state
    sta boss_phase
    sta boss_hit_fl
    sta pl_invuln
    sta pl_anim
    sta pl_dir
    lda #15                 ; start at the foot of the portrait
    sta kc
    lda #CV_LASTR
    sta kr
    lda #124
    sta cv_kx
    lda #220
    sta cv_ky
    lda #128
    sta qx
    lda #100
    sta qy
    lda #$05
    sta q_dir
    lda #50
    sta q_tmr
    sta sp_pos+1
    lda #<CV_CELLS
    sta cv_left_l
    lda #>CV_CELLS
    sta cv_left_h
    lda #$FF
    sta cv_rev
    lda #CV_GOAL
    sta boss_hp
    lda #$01
    sta hud_dirty
    sta cv_msgd
    lda max_pilot_hp
    bne @ho
    lda #$06
@ho:
    sta pl_hp

    ; Field: silk inside a rim
    lda #<cv_grid
    sta ptr0
    lda #>cv_grid
    sta ptr0+1
    ldx #$00
@gr:
    ldy #31
@gc:
    lda #$01
    cpx #$00
    beq @gs
    cpx #CV_LASTR
    beq @gs
    cpy #$02
    bcc @gs
    cpy #CV_LASTC
    bcs @gs
    lda #$00
@gs:
    sta (ptr0),y
    dey
    bpl @gc
    lda ptr0
    clc
    adc #$20
    sta ptr0
    bcc @gn
    inc ptr0+1
@gn:
    inx
    cpx #CV_LASTR+1
    bne @gr

    ; Screen: divider, the field, attributes
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$60
    sta PPUADDR
    lda #$02
    ldx #32
@dv:
    sta PPUDATA
    dex
    bne @dv
    lda #$00
    sta tmp5
@fr:
    ldx tmp5
    jsr cv_build_row        ; -> vram_buf: address, length, 30 tiles
    ldx #$00
    lda PPUSTATUS
    lda vram_buf
    sta PPUADDR
    lda vram_buf+1
    sta PPUADDR
@fc:
    lda vram_buf+3,x
    sta PPUDATA
    inx
    cpx #30
    bne @fc
    inc tmp5
    lda tmp5
    cmp #CV_LASTR+1
    bne @fr
    lda #$00
    sta vram_buf
    sta vram_len
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    ldx #$00
@at:
    lda cv_attr,x
    sta PPUDATA
    inx
    cpx #64
    bne @at

    lda #SONG_SKATEPUNK
    jsr call_audio_play_song
    jmp ppu_on

; =====================================================================
; FRAME TICK
; =====================================================================
b4_tick:
    lda pl_invuln
    beq @ni
    dec pl_invuln
@ni:
    lda boss_hit_fl
    beq @nh
    dec boss_hit_fl
@nh:
    lda cv_boomt
    beq @nb
    dec cv_boomt
@nb:
    ldy #$00
    lda cv_shake
    beq @sh
    dec cv_shake
    and #$03
    tay
@sh:
    lda cv_shk_x,y
    sta scroll_x
    lda cv_shk_y,y
    sta scroll_y

    lda boss_state
    beq @play
    cmp #ST_DYING
    beq @dying
    ; --- She is out of the silk: burst, then the seal breaks
    dec boss_tmr
    bne @wd
    jsr @still
    jmp boss_finish_victory
@wd:
    lda boss_tmr
    and #$07
    bne @draw
    jsr rng_next
    and #$1F
    clc
    adc qx
    sbc #15
    sta cv_boomx
    lda rng_hi
    and #$1F
    clc
    adc qy
    sbc #15
    sta cv_boomy
    lda #15
    sta cv_boomt
    lda #$05
    sta cv_shake
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
    jmp @draw
@dying:
    dec boss_tmr
    bne @draw
@lost:
    jsr @still
    jmp boss_finish_defeat
@still:
    lda #$00
    sta scroll_x
    sta scroll_y
    rts

@play:
    jsr cv_kael
    lda boss_state
    bne @draw
    jsr cv_queen
    jsr cv_sparks
    lda pl_hp
    beq @lost
@draw:
    jsr cv_hud
    jmp cv_draw

; =====================================================================
; FIELD HELPERS
; =====================================================================
; ptr0 = row X of the field (Y = column indexes it)
cv_row_ptr:
    lda cv_rowlo,x
    sta ptr0
    lda cv_rowhi,x
    sta ptr0+1
    rts

; Field value at screen point (cv_nx, cv_ny) -> A. Preserves nothing.
cv_at:
    lda cv_ny
    sec
    sbc #CV_TOP
    lsr a
    lsr a
    lsr a
    tax
    jsr cv_row_ptr
    lda cv_nx
    lsr a
    lsr a
    lsr a
    tay
    lda (ptr0),y
    rts

; =====================================================================
; KAEL
; =====================================================================
cv_kael:
    ; Glide towards the cell
    lda kc
    asl a
    asl a
    asl a
    adc #$04
    sec
    sbc cv_kx
    beq @gy
    bcs @gr
    dec cv_kx
    dec cv_kx
    dec cv_kx
    lda #$01
    sta pl_dir
    jmp @gc
@gr:
    inc cv_kx
    inc cv_kx
    inc cv_kx
    lda #$00
    sta pl_dir
@gc:
    lda kc                  ; snap when within a step
    asl a
    asl a
    asl a
    adc #$04
    sec
    sbc cv_kx
    clc
    adc #$02
    cmp #$05
    bcs @gy
    lda kc
    asl a
    asl a
    asl a
    adc #$04
    sta cv_kx
@gy:
    lda kr
    asl a
    asl a
    asl a
    adc #CV_TOP+4
    sec
    sbc cv_ky
    beq @arr
    bcs @gd
    dec cv_ky
    dec cv_ky
    dec cv_ky
    jmp @gs
@gd:
    inc cv_ky
    inc cv_ky
    inc cv_ky
@gs:
    lda kr
    asl a
    asl a
    asl a
    adc #CV_TOP+4
    sec
    sbc cv_ky
    clc
    adc #$02
    cmp #$05
    bcs @arr
    lda kr
    asl a
    asl a
    asl a
    adc #CV_TOP+4
    sta cv_ky
@arr:
    lda cv_step
    beq @go
    dec cv_step
@x: rts
@go:
    lda pad1
    and #$0F
    beq @x
    ldx kc
    ldy kr
    lsr a
    bcc @nr
    inx
    bne @try
@nr:
    lsr a
    bcc @nl
    dex
    jmp @try
@nl:
    lsr a
    bcc @nd
    iny
    bne @try
@nd:
    dey
@try:
    cpx #$01
    bcc @x
    cpx #CV_LASTC+1
    bcs @x
    cpy #CV_LASTR+1         ; also catches row -1
    bcs @x
    stx cv_nx
    sty cv_ny
    ldx cv_ny
    jsr cv_row_ptr
    ldy cv_nx
    lda (ptr0),y
    beq @silk
    cmp #$02
    beq @x                  ; never across your own line
    jsr @move
    lda cv_cut
    beq @x
    jmp cv_claim
@silk:
    lda cv_cut
    bne @cut
    lda pad1
    and #BTN_B
    beq @x
    lda #$01
    sta cv_cut
@cut:
    lda #$02
    sta (ptr0),y
    jsr @move
    ; Draw the new line cell
    ldx kr
    lda cv_scrlo,x
    ora kc
    tay
    lda cv_scrhi,x
    tax
    lda #CT_CUT
    jsr vram_queue_byte
    lda #SFX_BLIP
    jmp call_audio_play_sfx
@move:
    lda cv_nx
    sta kc
    lda cv_ny
    sta kr
    inc pl_anim
    lda #$02                ; one cell every 3 frames
    sta cv_step
    rts

; Kael is caught: no health bar can save him from the queen
cv_die:
    lda boss_state
    bne @x
    lda #ST_DYING
    sta boss_state
    lda #80
    sta boss_tmr
    lda #24
    sta cv_shake
    lda cv_kx
    sta cv_boomx
    lda cv_ky
    sta cv_boomy
    lda #15
    sta cv_boomt
    lda #$00
    sta pl_hp
    lda #$01
    sta hud_dirty
    lda #$02
    jsr cv_say
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@x: rts

cv_say:
    sta cv_msg
    lda #$01
    sta cv_msgd
    rts

; =====================================================================
; CLOSING A CUT
; =====================================================================
cv_claim:
    lda #$00
    sta cv_cut
    ; 1. The line becomes cleared ground
    lda #>cv_grid
    sta ptr0+1
    ldy #$00
    sty ptr0
    ldx #$03
@l:
    lda (ptr0),y
    cmp #$02
    bne @ln
    lda #$01
    sta (ptr0),y
@ln:
    iny
    bne @l
    inc ptr0+1
    dex
    bne @l

    ; 2. Flood the silk from the queen's own cell
    lda #<cv_queue
    sta cv_head
    sta cv_tail
    sta ptr1
    sta ptr2
    lda #>cv_queue
    sta cv_head+1
    sta cv_tail+1
    sta ptr1+1              ; ptr1 reads, ptr2 writes
    sta ptr2+1
    lda #$00
    sta cv_left_l
    sta cv_left_h
    lda qx
    sta cv_nx
    lda qy
    sta cv_ny
    jsr cv_at
    tya
    clc
    adc ptr0
    sta ptr0
    ldy #$00
    jsr @mark
@flood:
    lda ptr1
    cmp ptr2
    bne @pop
    lda ptr1+1
    cmp ptr2+1
    beq @filled
@pop:
    ldy #$00
    lda (ptr1),y
    sta tmp5
    iny
    lda (ptr1),y
    sta tmp6
    lda ptr1
    clc
    adc #$02
    sta ptr1
    bcc @p1
    inc ptr1+1
@p1:
    ldx #$03
@nb:
    lda tmp5
    clc
    adc cv_nb_lo,x
    sta ptr0
    lda tmp6
    adc cv_nb_hi,x
    sta ptr0+1
    ldy #$00
    jsr @mark
    dex
    bpl @nb
    bmi @flood
; If the cell at ptr0 is silk: mark it, count it, queue it
@mark:
    lda (ptr0),y
    bne @mx
    lda #$03
    sta (ptr0),y
    lda ptr0
    sta (ptr2),y
    iny
    lda ptr0+1
    sta (ptr2),y
    dey
    lda ptr2
    clc
    adc #$02
    sta ptr2
    bcc @m1
    inc ptr2+1
@m1:
    inc cv_left_l
    bne @mx
    inc cv_left_h
@mx:
    rts

    ; 3. Whatever the flood missed falls away
@filled:
    lda #>cv_grid
    sta ptr0+1
    ldy #$00
    sty ptr0
    ldx #$03
@f:
    lda (ptr0),y
    beq @clear
    cmp #$03
    bne @fn
    lda #$00
    beq @fs
@clear:
    lda #$01
@fs:
    sta (ptr0),y
@fn:
    iny
    bne @f
    inc ptr0+1
    dex
    bne @f

    ; 4. Percent = (588 - left) * 25 / 147
    lda #<CV_CELLS
    sec
    sbc cv_left_l
    sta tmp0
    lda #>CV_CELLS
    sbc cv_left_h
    sta tmp1
    lda #$00
    sta tmp2                ; product, 16 bit
    sta tmp3
    ldx #25
@mul:
    lda tmp2
    clc
    adc tmp0
    sta tmp2
    lda tmp3
    adc tmp1
    sta tmp3
    dex
    bne @mul
    ldx #$00
@div:
    lda tmp2
    sec
    sbc #147
    tay
    lda tmp3
    sbc #$00
    bcc @dd
    sta tmp3
    sty tmp2
    inx
    bne @div
@dd:
    stx cv_pct

    ; 5. Sweep the portrait in and react
    lda cv_rev
    bmi @rs
    inc cv_again
    bne @rv
@rs:
    lda #$00
    sta cv_rev
@rv:
    lda #$01
    sta hud_dirty
    lda #12
    sta boss_hit_fl
    sta cv_shake
    lda cv_pct
    cmp #CV_GOAL
    bcs @win
    lda #CV_GOAL
    sec
    sbc cv_pct
    sta boss_hp
    ldx #$00
    lda cv_pct
    cmp #25
    bcc @ph
    inx
    cmp #50
    bcc @ph
    inx
@ph:
    cpx boss_phase
    beq @ps
    stx boss_phase
    lda #$01
    cpx #$01
    beq @pm
    lda #$03
@pm:
    jsr cv_say
@ps:
    lda #SFX_POWER
    jmp call_audio_play_sfx
@win:
    ; Strip the rest of the silk too
    lda #>cv_grid
    sta ptr0+1
    ldy #$00
    sty ptr0
    ldx #$03
    lda #$01
@w:
    sta (ptr0),y
    iny
    bne @w
    inc ptr0+1
    dex
    bne @w
    lda #$00
    sta boss_hp
    lda #ST_WON
    sta boss_state
    lda #150
    sta boss_tmr
    lda #$04
    jsr cv_say
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

; =====================================================================
; THE QUEEN
; =====================================================================
cv_queen:
    ; New heading now and then; at Kael when a cut is open in later phases
    dec q_tmr
    bne @move
    jsr rng_next
    and #$1F
    clc
    adc #28
    sta q_tmr
    lda boss_phase
    beq @wander
    lda cv_cut
    beq @wander
    jsr cv_bearing
    jmp @turn
@wander:
    lda rng_hi
    and #$07
    sec
    sbc #$03
    clc
    adc q_dir
@turn:
    and #$0F
    sta q_dir
@move:
    ; --- X axis
    jsr cv_speed_ix
    lda cv_vel_lo,x
    clc
    adc qx_l
    sta tmp5
    lda cv_vel_hi,x
    sta tmp7
    adc qx
    sta tmp6                ; candidate X
    lda tmp7
    bmi @xl
    lda #CV_HALF
    bne @xp
@xl:
    lda #<-CV_HALF
@xp:
    clc
    adc tmp6
    sta cv_nx
    lda qy
    sta cv_pat
    ldx #$02
@xc:
    stx loop_i
    lda cv_pat
    clc
    adc cv_probe,x
    sta cv_ny
    jsr cv_at
    cmp #$01
    beq @xb
    ldx loop_i
    dex
    bpl @xc
    lda tmp5
    sta qx_l
    lda tmp6
    sta qx
    jmp @y
@xb:
    lda #$10                ; bounce: mirror the heading left-right
    sec
    sbc q_dir
    and #$0F
    sta q_dir
    ; --- Y axis: vy = speed * sin(heading - 4)
@y:
    lda q_dir
    pha
    sec
    sbc #$04
    and #$0F
    sta q_dir
    jsr cv_speed_ix
    pla
    sta q_dir
    lda cv_vel_lo,x
    clc
    adc qy_l
    sta tmp5
    lda cv_vel_hi,x
    sta tmp7
    adc qy
    sta tmp6
    lda tmp7
    bmi @yu
    lda #CV_HALF
    bne @yp
@yu:
    lda #<-CV_HALF
@yp:
    clc
    adc tmp6
    sta cv_ny
    ldx #$02
@yc:
    stx loop_i
    lda qx
    clc
    adc cv_probe,x
    sta cv_nx
    lda cv_ny
    pha
    jsr cv_at
    tay
    pla
    sta cv_ny
    cpy #$01
    beq @yb
    ldx loop_i
    dex
    bpl @yc
    lda tmp5
    sta qy_l
    lda tmp6
    sta qy
    jmp @touch
@yb:
    lda #$08                ; mirror up-down
    sec
    sbc q_dir
    and #$0F
    sta q_dir

@touch:
    lda cv_cut
    beq @x
    ; Body against Kael
    lda cv_kx
    sec
    sbc qx
    clc
    adc #CV_HALF+3
    cmp #CV_HALF*2+7
    bcs @line
    lda cv_ky
    sec
    sbc qy
    clc
    adc #CV_HALF+3
    cmp #CV_HALF*2+7
    bcs @line
@dead:
    jmp cv_die
    ; Body against the line: nine points, at most 11 px apart
@line:
    ldx #$08
@lp:
    stx loop_i
    lda qx
    clc
    adc cv_body_x,x
    sta cv_nx
    lda qy
    clc
    adc cv_body_y,x
    sta cv_ny
    jsr cv_at
    cmp #$02
    beq @dead
    ldx loop_i
    dex
    bpl @lp
@x: rts

; X = index of q_dir in the velocity tables for this phase
cv_speed_ix:
    lda boss_phase
    asl a
    asl a
    asl a
    asl a
    ora q_dir
    tax
    rts

; A = heading from the queen to Kael (eight ways)
cv_bearing:
    ldx #$00
    lda cv_kx
    sec
    sbc qx
    bcs @r
    ldx #$02
    eor #$FF
    adc #$01
@r:
    sta tmp0
    lda cv_ky
    sec
    sbc qy
    bcs @d
    inx
    eor #$FF
    adc #$01
@d:
    sta tmp1
    lsr a
    cmp tmp0
    bcs @vert
    lda tmp0
    lsr a
    cmp tmp1
    bcs @horz
    lda cv_diag,x
    rts
@vert:
    lda cv_vert,x
    rts
@horz:
    lda cv_horz,x
    rts

; =====================================================================
; RIM SPARKS
; =====================================================================
cv_sparks:
    lda frame_lo
    and #$03
    bne @hit
    inc sp_pos
    lda sp_pos
    cmp #CV_RIM
    bcc @b
    lda #$00
    sta sp_pos
@b:
    dec sp_pos+1
    bpl @hit
    lda #CV_RIM-1
    sta sp_pos+1
@hit:
    ldx boss_phase
    beq @x
@lp:
    dex
    bmi @x
    stx loop_i
    jsr cv_spark_xy
    ldx loop_i
    lda cv_kx
    sec
    sbc tmp0
    clc
    adc #$06
    cmp #$0D
    bcs @lp
    lda cv_ky
    sec
    sbc tmp1
    clc
    adc #$06
    cmp #$0D
    bcs @lp
    lda pl_invuln
    bne @lp
    lda #70
    sta pl_invuln
    lda #$01
    sta hud_dirty
    dec pl_hp
    lda #SFX_DASH
    jmp call_audio_play_sfx
@x: rts

; tmp0, tmp1 = centre of spark X. Rim order: top, right, bottom, left.
cv_spark_xy:
    lda sp_pos,x
    cmp #29
    bcs @right
    adc #$01
    ldy #$00
    beq @put
@right:
    sbc #29
    cmp #22
    bcs @bot
    tay
    lda #CV_LASTC
    bne @put
@bot:
    sbc #22
    cmp #29
    bcs @left
    sta tmp0
    lda #CV_LASTC
    sec
    sbc tmp0
    ldy #CV_LASTR
    bne @put
@left:
    sbc #29
    sta tmp0
    lda #CV_LASTR
    sec
    sbc tmp0
    tay
    lda #$01
@put:
    asl a
    asl a
    asl a
    clc
    adc #$04
    sta tmp0
    tya
    asl a
    asl a
    asl a
    clc
    adc #CV_TOP+4
    sta tmp1
    rts

; =====================================================================
; HUD AND REVEAL: one job a frame
; =====================================================================
; Field row X as a VRAM packet at vram_buf
cv_build_row:
    lda cv_scrhi,x
    sta vram_buf
    lda cv_scrlo,x
    ora #$01
    sta vram_buf+1
    lda #30
    sta vram_buf+2
    jsr cv_row_ptr
    lda cv_artlo,x
    sta ptr1
    lda cv_arthi,x
    sta ptr1+1
    lda #$00
    cpx #$00
    beq @rim
    cpx #CV_LASTR
    beq @rim
    lda #$01
@rim:
    sta tmp0                ; 0 = the whole row is rim
    ldy #30
@c:
    lda tmp0
    beq @edge
    cpy #$01
    beq @edge
    cpy #CV_LASTC
    beq @edge
    lda (ptr0),y
    beq @silk
    cmp #$02
    beq @cut
    lda (ptr1),y
    jmp @s
@silk:
    lda #CT_SILK
    bne @s
@cut:
    lda #CT_CUT
    bne @s
@edge:
    lda #CT_EDGE
@s:
    sta vram_buf+2,y
    dey
    bne @c
    lda #$00
    sta vram_buf+33
    rts

cv_hud:
    lda vram_len
    beq @free
@x: rts
@free:
    lda cv_rev
    bmi @bar
    tax
    jsr cv_build_row
    lda #33
    sta vram_len
    inc cv_rev
    lda cv_rev
    cmp #CV_LASTR+1
    bcc @x
    lda #$FF
    sta cv_rev
    lda cv_again
    beq @x
    lda #$00
    sta cv_again
    sta cv_rev
    rts
@bar:
    lda hud_dirty
    beq @msg
    lda #$00
    sta hud_dirty
    ldx #29                 ; row 1 template
@t:
    lda cv_hud1,x
    sta vram_buf+3,x
    dex
    bpl @t
    lda #$20
    sta vram_buf
    lda #$21
    sta vram_buf+1
    lda #30
    sta vram_buf+2
    ldx #$00
@p:
    lda #$0A
    cpx pl_hp
    bcs @pq
    lda #$09
@pq:
    sta vram_buf+8,x
    inx
    cpx max_pilot_hp
    bcs @pd
    cpx #$08
    bne @p
@pd:
    ldx #'0'                ; percent, two digits (99 is the most it can show)
    lda cv_pct
@ten:
    cmp #10
    bcc @one
    sbc #10
    inx
    bne @ten
@one:
    ora #'0'
    sta vram_buf+27
    stx vram_buf+26
    lda #$00
    sta vram_buf+33
    lda #33
    sta vram_len
    rts
@msg:
    lda cv_msgd
    jeq @x
    lda #$00
    sta cv_msgd
    ldy cv_msg
    lda cv_msg_lo,y
    sta ptr0
    lda cv_msg_hi,y
    sta ptr0+1
    lda #$20
    sta vram_buf
    lda #$41
    sta vram_buf+1
    lda #28
    sta vram_buf+2
    ldy #27
@mc:
    lda (ptr0),y
    sta vram_buf+3,y
    dey
    bpl @mc
    lda #$00
    sta vram_buf+31
    lda #31
    sta vram_len
    rts

; =====================================================================
; DRAW
; =====================================================================
cv_draw:
    lda boss_state          ; Kael is gone once she has caught him
    cmp #ST_DYING
    beq @boom
    lda pl_invuln
    and #$04
    bne @boom
    lda cv_kx
    sec
    sbc #$08
    sta tmp0
    lda cv_ky
    sec
    sbc #$0A
    sta tmp1
    lda pl_anim
    and #$02
    asl a
    sta tmp2
    lda #$00
    ldy cv_cut
    beq @k1
    lda frame_lo            ; the shear glows while a cut is open
    and #$04
    beq @k1
    lda #$02
@k1:
    ldy pl_dir
    beq @k2
    ora #$40
@k2:
    sta tmp3
    jsr oam_push_16x16

@boom:
    lda cv_boomt
    beq @queen
    lsr a
    lsr a
    tay
    lda cv_boom_fr,y
    sta tmp2
    ldx cv_boomx
    ldy cv_boomy
    jsr cv_quad

@queen:
    lda boss_state
    cmp #ST_WON
    bne @q0
    lda boss_tmr
    cmp #60
    bcc @sparks             ; burst
    and #$02
    beq @sparks
@q0:
    lda #CS_QUEEN
    sta tmp2
    lda frame_lo
    and #$04
    beq @qf
    lda #CS_QUEEN+9
    sta tmp2
@qf:
    lda #$01
    ldy boss_hit_fl
    beq @qp
    lda #$03
@qp:
    sta tmp3
    lda qy
    sec
    sbc #12
    sta tmp1
    lda #$03
    sta tmp5
@qr:
    lda qx
    sec
    sbc #12
    sta tmp0
    ldx #$03
@qc:
    stx ptr1
    jsr oam_push
    ldx ptr1
    inc tmp2
    lda tmp0
    clc
    adc #$08
    sta tmp0
    dex
    bne @qc
    lda tmp1
    clc
    adc #$08
    sta tmp1
    dec tmp5
    bne @qr

@sparks:
    lda boss_state
    bne @x
    ldx boss_phase
@sl:
    dex
    bmi @x
    stx loop_i
    jsr cv_spark_xy
    lda tmp0
    sec
    sbc #$04
    sta tmp0
    lda tmp1
    sec
    sbc #$04
    sta tmp1
    lda frame_lo
    lsr a
    lsr a
    and #$01
    clc
    adc #CS_SPARK
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push
    ldx loop_i
    jmp @sl
@x: rts

; 16x16 blast from quarter tile tmp2, centred on (X, Y)
cv_quad:
    txa
    sec
    sbc #$08
    sta tmp0
    tya
    sec
    sbc #$08
    sta tmp1
    lda #$03
    jsr @one
    lda tmp0
    clc
    adc #$08
    sta tmp0
    lda #$43
    jsr @one
    lda tmp1
    clc
    adc #$08
    sta tmp1
    lda #$C3
    jsr @one
    lda tmp0
    sec
    sbc #$08
    sta tmp0
    lda #$83
@one:
    sta tmp3
    jmp oam_push

; =====================================================================
; DATA
; =====================================================================
cv_spr_pals:
    .byte $0F,$01,$21,$30,  $0F,$06,$27,$30,  $0F,$12,$2C,$30,  $0F,$16,$28,$30

cv_rowlo:
    .repeat 23, i
    .byte <(cv_grid + i * 32)
    .endrepeat
cv_rowhi:
    .repeat 23, i
    .byte >(cv_grid + i * 32)
    .endrepeat
cv_scrlo:
    .repeat 23, i
    .byte <($20A0 + i * 32)
    .endrepeat
cv_scrhi:
    .repeat 23, i
    .byte >($20A0 + i * 32)
    .endrepeat
cv_artlo:
    .repeat 23, i
    .byte <(cv_art + i * 32)
    .endrepeat
cv_arthi:
    .repeat 23, i
    .byte >(cv_art + i * 32)
    .endrepeat

cv_nb_lo:    .byte <-1, 1, <-32, 32
cv_nb_hi:    .byte $FF, 0, $FF, 0
cv_probe:    .byte <-CV_HALF, 0, CV_HALF
cv_body_x:   .byte 0, <-CV_HALF, 0, CV_HALF, <-CV_HALF, CV_HALF, <-CV_HALF, 0, CV_HALF
cv_body_y:   .byte 0, <-CV_HALF, <-CV_HALF, <-CV_HALF, 0, 0, CV_HALF, CV_HALF, CV_HALF
; Indexed by: +2 Kael is left, +1 Kael is above
cv_diag:     .byte 6, 2, 10, 14
cv_vert:     .byte 8, 0, 8, 0
cv_horz:     .byte 4, 4, 12, 12
cv_shk_x:    .byte 0, 2, 0, 1
cv_shk_y:    .byte 0, 1, 2, 0
cv_boom_fr:  .byte CS_BOOM+3, CS_BOOM+2, CS_BOOM+1, CS_BOOM

;                   012345678901234567890123456789
cv_hud1:     .byte "KAEL:         CLEARED: 00%/80%"
cv_msg_lo:   .byte <cv_m0, <cv_m1, <cv_m2, <cv_m3, <cv_m4
cv_msg_hi:   .byte >cv_m0, >cv_m1, >cv_m2, >cv_m3, >cv_m4
;                   0123456789012345678901234567
cv_m0:       .byte "HOLD B AND MOVE TO CUT SILK "
cv_m1:       .byte "A SPARK RUNS THE RIM! MOVE! "
cv_m2:       .byte "THE LOOM QUEEN CAUGHT YOU!  "
cv_m3:       .byte "SHE IS FURIOUS! CUT SMALLER!"
cv_m4:       .byte "THE VEIL FALLS AWAY!        "
