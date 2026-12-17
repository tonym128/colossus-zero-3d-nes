; =====================================================================
; COLOSSUS ZERO — BOSS 8: ARCHON KRAAL, "IRON BASTION" (BANK15 @ $8000)
; On foot in the warlord's throne hall, against his hovering war-mech.
;   Phase 1 (64..49): untouchable until both shield generators are smashed
;   Phase 2 (48..33): mortar shells rain on the whole deck
;   Phase 3 (32..17): enraged, twin-cannon spiral
;   Phase 4 (16..1):  cannons torn off; Aegis breaks in and opens fire
; LEFT/RIGHT run   A jump   DOWN drop off a gantry   B fire upward
; Art, arena and tile tables come from tools/bastion_art.py.
; =====================================================================

.segment "BANK15"
.include "gen/bastion_tables.inc"

B8_MAX_HP = 64
KB_DECK   = 136             ; Kael's Y on a gantry / on the main deck
KB_FLOOR  = 184
KB_Y      = 48              ; mech top edge
KB_AG_X   = 24              ; where Aegis hovers
KB_AG_Y   = 96
NDAN      = 12

kb_x     = b_var0           ; mech spans kb_x-16 .. kb_x+31
kb_dir   = b_var1
kb_pat   = b_var2
kb_gens  = b_var3           ; bit 0 / 1 = left / right generator destroyed
kb_spin  = b_var4
kb_agt   = b_var5           ; Aegis: frames since the last shot
kb_agy   = b_var6           ; Aegis: 0 = not here yet
kb_flash = b_var7           ; cannon muzzle flash
kb_beam  = fm_hx_lo         ; Aegis beam on screen
kb_msg   = fm_hx_hi         ; HUD line shown
kb_msgd  = fm_hy            ; ...and whether it still has to be drawn
kb_shake = fm_ty
kb_boom  = fm_hist_idx      ; generator blast timer, bit 7 = right one

b8_init:
    lda #$00
    sta hud_split_en
    sta scroll_x
    sta scroll_y
    jsr ppu_off
    jsr clear_nametable_1
    jsr boss_load_shared_chr
    ldx #$01
@chr:
    lda kb_chr_bg,x
    sta MMC5_CHR_SP2,x
    sta MMC5_CHR_BG2,x
    lda kb_chr_spr,x
    sta MMC5_CHR_SP5,x
    dex
    bpl @chr

    lda #<kb_nt_rle
    sta ptr0
    lda #>kb_nt_rle
    sta ptr0+1
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$00
    sta PPUADDR
    jsr rle_to_ppu

    ldx #15
@pal:
    lda kb_pals,x
    sta pal_buf,x
    lda kb_spr_pals,x
    sta pal_buf+16,x
    dex
    bpl @pal

    lda #B8_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta boss_hit_fl
    ldx #$07
@bv:
    sta b_var0,x
    dex
    bpl @bv
    sta kb_beam
    sta kb_msg
    sta kb_shake
    sta kb_boom
    sta pl_invuln
    sta pl_vy_hi
    sta pl_shoot_cd
    sta pl_dir
    sta pl_anim
    lda #120
    sta pl_x_lo
    sta kb_x
    lda #KB_FLOOR
    sta pl_y
    lda #$01
    sta pl_ground
    sta hud_dirty
    sta kb_msgd
    lda max_pilot_hp
    bne @ho
    lda #$08
@ho:
    sta pl_hp

    ldx #15
    lda #$00
@cd:
    sta dan_act,x
    dex
    bpl @cd
    ldx #$03
@cb:
    sta pb_act,x
    dex
    bpl @cb

    lda #SONG_SPEEDMETAL
    jsr call_audio_play_song
    jmp ppu_on

; =====================================================================
; FRAME TICK
; =====================================================================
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
    lda kb_flash
    beq @nf
    dec kb_flash
@nf:
    lda kb_beam
    beq @nb
    dec kb_beam
@nb:
    lda kb_boom
    and #$7F
    beq @nk
    dec kb_boom
@nk:
    ; Screen shake
    ldy #$00
    lda kb_shake
    beq @sh
    dec kb_shake
    and #$03
    tay
@sh:
    lda kb_shk_x,y
    sta scroll_x
    lda kb_shk_y,y
    sta scroll_y

    lda boss_state
    cmp #$03
    bne @alive
    ; The mech burns for 96 frames, then the last seal breaks
    dec boss_tmr
    bne @dd
    lda #$00
    sta scroll_x
    sta scroll_y
    jmp boss_finish_victory
@dd:
    lda boss_tmr
    and #$07
    bne @dr
    lda #$06
    sta kb_shake
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
@dr:
    jsr kb_hud
    jmp kb_draw

@alive:
    jsr kb_player
    jsr kb_mech
    jsr kb_shots
    jsr kb_ordnance
    lda pl_hp
    beq @lost               ; leave from here: the exit switches this bank out
    jsr kb_hud
    jmp kb_draw
@lost:
    lda #$00
    sta scroll_x
    sta scroll_y
    jmp boss_finish_defeat

; =====================================================================
; KAEL
; =====================================================================
kb_player:
    lda pad1
    and #BTN_LEFT
    beq @mr
    inc pl_anim
    lda #$01
    sta pl_dir
    lda pl_x_lo
    cmp #18
    bcc @jump
    sbc #$02
    sta pl_x_lo
    jmp @jump
@mr:
    lda pad1
    and #BTN_RIGHT
    beq @still
    inc pl_anim
    lda #$00
    sta pl_dir
    lda pl_x_lo
    cmp #224
    bcs @jump
    adc #$02
    sta pl_x_lo
    jmp @jump
@still:
    lda #$00
    sta pl_anim

@jump:
    lda pl_ground
    beq @air
    lda pad1_new
    and #BTN_A
    beq @edge
    lda #$00
    sta pl_ground
    lda #<-7
    sta pl_vy_hi
    lda #SFX_MOVE
    jsr call_audio_play_sfx
    jmp @fire
@edge:
    lda pl_y
    cmp #KB_DECK
    bne @fire
    lda pad1_new
    and #BTN_DOWN
    bne @drop
    jsr kb_over_deck
    bcs @fire
@drop:
    lda #KB_DECK+10         ; below the gantry's landing band
    sta pl_y
    lda #$00
    sta pl_ground
    lda #$02
    sta pl_vy_hi
    jmp @fire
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
    bmi @fire
    lda pl_y
    cmp #KB_FLOOR
    bcs @floor
    cmp #KB_DECK
    bcc @fire
    cmp #KB_DECK+10
    bcs @fire
    jsr kb_over_deck
    bcc @fire
    lda #KB_DECK
    bne @land
@floor:
    lda #KB_FLOOR
@land:
    sta pl_y
    lda #$00
    sta pl_vy_hi
    lda #$01
    sta pl_ground

@fire:
    lda pad1
    and #BTN_B
    beq @x
    lda pl_shoot_cd
    bne @x
    ldx #$03
@fb:
    lda pb_act,x
    beq @sb
    dex
    bpl @fb
@x: rts
@sb:
    lda #$0A
    sta pl_shoot_cd
    lda #$01
    sta pb_act,x
    lda pl_x_lo
    clc
    adc #$04
    sta pb_x_lo,x
    lda pl_y
    sta pb_y,x
    lda #SFX_SHOT
    jmp call_audio_play_sfx

; C set if Kael's feet are over a gantry
kb_over_deck:
    lda pl_x_lo
    cmp #22
    bcc @x
    cmp #92
    bcc @yes
    cmp #150
    bcc @x
    cmp #220
    bcc @yes
    clc
@x: rts
@yes:
    sec
    rts

; =====================================================================
; KRAAL
; =====================================================================
kb_mech:
    ldy boss_phase
    lda kb_dir
    bne @left
    inc kb_x
    lda kb_x
    cmp kb_max,y
    bcc @aegis
    inc kb_dir
    bne @aegis
@left:
    dec kb_x
    lda kb_x
    cmp kb_min,y
    bcs @aegis
    lda #$00
    sta kb_dir

@aegis:
    cpy #$03
    bne @emit
    lda kb_agy
    cmp #KB_AG_Y
    bcs @gun
    adc #$02
    sta kb_agy
    jmp @emit
@gun:
    inc kb_agt
    lda kb_agt
    cmp #55
    bcc @emit
    lda #$00
    sta kb_agt
    lda #12
    sta kb_beam
    lda #$02
    jsr kb_hurt
    lda boss_state
    bne @x
    lda #SFX_LANCE
    jsr call_audio_play_sfx

@emit:
    inc kb_pat
    ldy boss_phase
    lda kb_rate,y
    cmp kb_pat
    bcs @x
    lda #$00
    sta kb_pat
    ldx #NDAN-1
@fd:
    lda dan_act,x
    beq @sd
    dex
    bpl @fd
@x: rts
@sd:
    cpy #$01
    bne @cannon
    ; Mortar: drops from the girder anywhere over the deck
    inc dan_act,x
    jsr rng_next
    and #$7F
    sta dan_x,x
    lda rng_hi
    and #$3F
    clc
    adc dan_x,x
    adc #24
    sta dan_x,x
    lda #KB_Y
    sta dan_y,x
    lda #$00
    sta dan_dx,x
    lda #$03
    sta dan_dy,x
    rts
@cannon:
    inc dan_act,x
    lda #$08
    sta kb_flash
    lda kb_spin
    and #$07
    tay
    lda kb_vx,y
    sta dan_dx,x
    lda kb_vy,y
    sta dan_dy,x
    inc kb_spin
    lda boss_phase
    cmp #$03
    beq @core
    tya                     ; alternate left and right barrels
    and #$01
    tay
    lda kb_barrel,y
    jmp @px
@core:
    lda #$04
@px:
    clc
    adc kb_x
    sta dan_x,x
    lda #KB_Y+36
    sta dan_y,x
    rts

; A = damage
kb_hurt:
    sta tmp0
    lda boss_state
    bne @x
    lda #$06
    sta boss_hit_fl
    lda #$01
    sta hud_dirty
    lda boss_hp
    sec
    sbc tmp0
    beq @die
    bcc @die
    sta boss_hp
    ldy #$03
    cmp #17
    bcc @ph
    dey
    cmp #33
    bcc @ph
    dey
    cmp #49
    bcc @ph
    dey
@ph:
    cpy boss_phase
    beq @hit
    sty boss_phase
    lda kb_phase_msg,y
    jsr kb_say
    lda #20
    sta kb_shake
    lda #SFX_ALARM
    cpy #$03
    bne @sfx
    lda #36                 ; Aegis drops in from under the girder
    sta kb_agy
    lda #$00
    sta kb_agt
    lda #SFX_EXPLODE        ; ...as the cannons come off
@sfx:
    jmp call_audio_play_sfx
@hit:
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@die:
    lda #$00
    sta boss_hp
    sta kb_beam
    ldx #NDAN-1
@cd:
    sta dan_act,x
    dex
    bpl @cd
    ldx #$03
@cb:
    sta pb_act,x
    dex
    bpl @cb
    lda #$03
    sta boss_state
    lda #96
    sta boss_tmr
    lda #30
    sta kb_shake
    lda #MSG_KDEAD
    jsr kb_say
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@x: rts

kb_say:
    sta kb_msg
    lda #$01
    sta kb_msgd
    rts

; =====================================================================
; KAEL'S SHOTS
; =====================================================================
kb_shots:
    ldx #$03
@bl:
    lda pb_act,x
    beq @bn
    lda pb_y,x
    sec
    sbc #$05
    sta pb_y,x
    cmp #KB_Y
    bcc @gone
    cmp #84
    bcs @bn
    lda boss_phase
    bne @core
    ; Generators
    ldy #$01
@gn:
    lda kb_gens
    and kb_bit,y
    bne @next
    lda pb_x_lo,x
    sec
    sbc kb_gen_x,y
    clc
    adc #$08
    cmp #$14
    bcc @gen
@next:
    dey
    bpl @gn
@core:
    lda pb_x_lo,x
    sec
    sbc kb_x
    clc
    adc #18
    cmp #44
    bcs @bn
    lda #$00
    sta pb_act,x
    stx loop_i
    ldy boss_phase
    bne @dmg
    ldy kb_gens
    cpy #$03
    beq @dmg
    lda #SFX_SHIELD         ; the ward eats it
    jsr call_audio_play_sfx
    jmp @hdone
@dmg:
    lda #$01
    jsr kb_hurt
@hdone:
    ldx loop_i
    jmp @bn
@gone:
    lda #$00
    sta pb_act,x
@bn:
    dex
    bpl @bl
    rts
@gen:
    lda #$00
    sta pb_act,x
    lda kb_gens
    ora kb_bit,y
    sta kb_gens
    lda kb_blast,y
    sta kb_boom
    lda #12
    sta kb_shake
    stx loop_i
    tya                     ; turn the dead coil to rust: two attribute bytes
    asl a
    asl a
    tax
    jsr @rust
    inx
    inx
    jsr @rust
    lda kb_gens
    cmp #$03
    bne @snd
    lda #MSG_KOPEN
    jsr kb_say
@snd:
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
    ldx loop_i
    jmp @bn
@rust:
    txa
    pha
    ldy kb_dead,x
    lda kb_dead+1,x
    ldx #$23
    jsr vram_queue_byte
    pla
    tax
    rts

; =====================================================================
; SHELLS AND PLASMA
; =====================================================================
kb_ordnance:
    ldx #NDAN-1
@dl:
    lda dan_act,x
    beq @dn
    lda dan_x,x
    clc
    adc dan_dx,x
    sta dan_x,x
    cmp #$08
    bcc @dk
    cmp #244
    bcs @dk
    lda dan_y,x
    clc
    adc dan_dy,x
    sta dan_y,x
    cmp #194
    bcs @dk
    lda pl_x_lo
    clc
    adc #$04
    sec
    sbc dan_x,x
    bcs @dxp
    eor #$FF
    adc #$01
@dxp:
    cmp #$06
    bcs @dn
    lda pl_y
    clc
    adc #$05
    sec
    sbc dan_y,x
    bcs @dyp
    eor #$FF
    adc #$01
@dyp:
    cmp #$08
    bcs @dn
    lda #$00
    sta dan_act,x
    lda pl_invuln
    bne @dn
    lda #45
    sta pl_invuln
    lda #$01
    sta hud_dirty
    dec pl_hp
    beq @dead
    stx loop_i
    lda #SFX_DASH
    jsr call_audio_play_sfx
    ldx loop_i
    jmp @dn
@dk:
    lda #$00
    sta dan_act,x
@dn:
    dex
    bpl @dl
@dead:
    rts

; =====================================================================
; HUD: one packet group a frame, so vblank never overruns
; =====================================================================
kb_hud:
    lda vram_len
    beq @free
@x: rts
@free:
    lda hud_dirty
    beq @msg
    lda #$00
    sta hud_dirty
    ldx #$00
    lda #$26                ; Kael: 8 pips
    ldy pl_hp
    jsr @bar
    lda boss_hp
    clc
    adc #$07
    lsr a
    lsr a
    lsr a
    tay
    lda #$36                ; Kraal: 8 pips of 8
    jsr @bar
    jmp @end
@msg:
    lda kb_msgd
    beq @furnace
    lda #$00
    sta kb_msgd
    ldy kb_msg
    lda kb_msg_lo,y
    sta ptr0
    lda kb_msg_hi,y
    sta ptr0+1
    ldx #$00
    lda #$20
    sta vram_buf,x
    inx
    lda #$41
    sta vram_buf,x
    inx
    lda #28
    sta vram_buf,x
    inx
    ldy #$00
@mc:
    lda (ptr0),y
    sta vram_buf,x
    inx
    iny
    cpy #28
    bne @mc
@end:
    lda #$00
    sta vram_buf,x
    stx vram_len
    rts
@furnace:                   ; the fire breathes
    lda frame_lo
    and #$07
    bne @x
    lda frame_lo
    lsr a
    lsr a
    lsr a
    and #$03
    tay
    lda kb_glow,y
    sta pal_buf+11
    lda #$01
    sta pal_dirty
    rts
; 8-pip bar at $20xx = A, Y pips lit, appended at vram_buf+X
@bar:
    sty tmp0
    pha
    lda #$20
    sta vram_buf,x
    inx
    pla
    sta vram_buf,x
    inx
    lda #$08
    sta vram_buf,x
    inx
    ldy #$00
@p:
    lda #$0A
    cpy tmp0
    bcs @pq
    lda #$09
@pq:
    sta vram_buf,x
    inx
    iny
    cpy #$08
    bne @p
    rts

; =====================================================================
; DRAW
; =====================================================================
kb_draw:
    ; --- Kael
    lda pl_invuln
    and #$04
    bne @sk
    lda pl_x_lo
    sta tmp0
    lda pl_y
    sta tmp1
    ldy #$08                ; airborne
    lda pl_ground
    beq @fr
    ldy #$00
    lda pl_anim
    and #$08
    beq @fr
    ldy #$04
@fr:
    sty tmp2
    lda #$00
    ldy pl_dir
    beq @kp
    lda #$40
@kp:
    sta tmp3
    jsr oam_push_16x16
@sk:

    ; --- Kael's shots
    ldx #$03
@bl:
    lda pb_act,x
    beq @bn
    lda pb_x_lo,x
    sta tmp0
    lda pb_y,x
    sta tmp1
    lda #KS_BOLT
    sta tmp2
    lda #$00
    sta tmp3
    jsr kb_push
@bn:
    dex
    bpl @bl

    ; --- Blasts over a generator, or all over a dying mech
    lda kb_boom
    beq @nob
    and #$7F
    beq @nob
    lsr a
    lsr a
    tay
    ldx kb_boom_fr,y
    ldy #184
    lda kb_boom
    bmi @gb
    ldy #40
@gb:
    tya
    clc
    adc #16
    ldy #76
    jsr kb_quad
@nob:
    lda boss_state
    beq @body
    ldx #$02
@db:
    stx loop_i
    lda boss_tmr
    clc
    adc kb_die_ph,x
    tax
    and #$0F
    lsr a
    lsr a
    tay
    lda kb_boom_fr,y
    sta tmp5
    txa
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc loop_i
    and #$07
    tay
    lda kb_die_y,y
    sta tmp1
    lda kb_die_x,y
    clc
    adc kb_x
    ldx tmp5
    ldy tmp1
    jsr kb_quad
    ldx loop_i
    dex
    bpl @db
    ; the hull flickers away
    lda boss_tmr
    cmp #40
    bcs @body
    and #$02
    beq @body
    jmp @aegis

    ; --- Kraal: 6x5 tiles, right half mirrored
@body:
    lda #$01
    ldy boss_hit_fl
    beq @bp
    lda #$03
@bp:
    sta tmp7
    ldx #KT_F2
    lda boss_phase
    cmp #$03
    beq @tb
    ldx #KT_F0
    lda kb_flash
    beq @tb
    ldx #KT_F1
@tb:
    lda frame_lo            ; hover bob
    lsr a
    lsr a
    lsr a
    lsr a
    and #$03
    tay
    lda kb_bob,y
    clc
    adc #KB_Y
    sta tmp1
    lda #$05
    sta tmp5
@row:
    ldy #$00
@col:
    sty tmp6
    lda kb_half,x
    beq @nc
    sta tmp2
    lda kb_x
    clc
    adc kb_col_l,y
    sta tmp0
    lda tmp7
    sta tmp3
    jsr kb_push
    ldy tmp6
    lda kb_x
    clc
    adc kb_col_r,y
    sta tmp0
    lda tmp7
    ora #$40
    sta tmp3
    jsr kb_push
@nc:
    inx
    ldy tmp6
    iny
    cpy #$03
    bne @col
    lda tmp1
    clc
    adc #$08
    sta tmp1
    dec tmp5
    bne @row

    ; --- Ward: motes circle the mech until both generators are gone
    lda boss_phase
    bne @aegis
    lda kb_gens
    cmp #$03
    beq @aegis
    ldx #$05
@wl:
    txa
    asl a
    sta tmp0
    lda frame_lo
    lsr a
    lsr a
    lsr a
    clc
    adc tmp0
@wm:
    cmp #12
    bcc @wo
    sbc #12
    bcs @wm
@wo:
    tay
    lda kb_ward_x,y
    clc
    adc kb_x
    sta tmp0
    lda kb_ward_y,y
    sta tmp1
    lda frame_lo
    lsr a
    lsr a
    and #$01
    clc
    adc #KS_WARD
    sta tmp2
    lda #$00
    sta tmp3
    jsr kb_push
    dex
    bpl @wl

    ; --- Aegis
@aegis:
    lda kb_agy
    bne @ag
    jmp @ord
@ag:
    sta tmp1
    ldx #$00
    stx tmp7
    lda #$04
    sta tmp5
@ar:
    ldy #$00
@ac:
    sty tmp6
    lda kb_aegis,x
    beq @an
    sta tmp2
    lda kb_ag_l,y
    sta tmp0
    lda #$00
    sta tmp3
    jsr kb_push
    ldy tmp6
    lda kb_ag_r,y
    sta tmp0
    lda #$40
    sta tmp3
    jsr kb_push
@an:
    inx
    ldy tmp6
    iny
    cpy #$02
    bne @ac
    lda tmp1
    clc
    adc #$08
    sta tmp1
    dec tmp5
    bne @ar
    ; boosters
    lda frame_lo
    lsr a
    and #$01
    clc
    adc #KS_FLAME
    sta tmp2
    lda #$02
    sta tmp3
    lda #KB_AG_X+6
    sta tmp0
    jsr kb_push
    lda #KB_AG_X+18
    sta tmp0
    jsr kb_push
    ; beam: four bolts from chest to mech
    lda kb_beam
    beq @ord
    lda kb_x
    sec
    sbc #KB_AG_X+8
    lsr a
    lsr a
    sta tmp5
    lda #KB_AG_X+20
    sta tmp0
    lda #KB_AG_Y+4
    sta tmp1
    lda #KS_BEAM
    sta tmp2
    lda #$80
    sta tmp3
    ldx #$03
@bm:
    jsr kb_push
    lda tmp0
    clc
    adc tmp5
    sta tmp0
    lda tmp1
    sec
    sbc #$07
    sta tmp1
    dex
    bpl @bm

    ; --- Ordnance
@ord:
    lda frame_lo
    lsr a
    lsr a
    and #$01
    ldy #KS_ORB
    ldx boss_phase
    cpx #$01
    bne @ok
    ldy #KS_SHELL
@ok:
    sty tmp2
    clc
    adc tmp2
    sta tmp2
    lda #$02
    sta tmp3
    ldx #NDAN-1
@dl:
    lda dan_act,x
    beq @dn
    lda dan_x,x
    sta tmp0
    lda dan_y,x
    sta tmp1
    jsr kb_push
@dn:
    dex
    bpl @dl
    rts

; oam_push that preserves X and leaves tmp0..tmp3 alone
kb_push:
    stx ptr1
    jsr oam_push
    ldx ptr1
    rts

; 16x16 blast from quarter tile X, centred on (A, Y)
kb_quad:
    sec
    sbc #$08
    sta tmp0
    tya
    sec
    sbc #$08
    sta tmp1
    stx tmp2
    lda #$02
    jsr @one
    lda tmp0
    clc
    adc #$08
    sta tmp0
    lda #$42
    jsr @one
    lda tmp1
    clc
    adc #$08
    sta tmp1
    lda #$C2
    jsr @one
    lda tmp0
    sec
    sbc #$08
    sta tmp0
    lda #$82
@one:
    sta tmp3
    jmp oam_push

; =====================================================================
; DATA
; =====================================================================
kb_spr_pals:
    .byte $0F,$01,$21,$30,  $0F,$06,$16,$27,  $0F,$17,$28,$30,  $0F,$16,$38,$30

; Per phase
kb_min:       .byte 80, 56, 56, 56      ; the shielded mech stays between the generators
kb_max:       .byte 152, 184, 184, 184
kb_rate:      .byte 26, 23, 20, 17
kb_phase_msg: .byte 0, 2, 3, 4

kb_vx:        .byte $02, $01, $00, $FF, $FE, $FF, $00, $01
kb_vy:        .byte $02, $02, $03, $02, $02, $02, $02, $02
kb_barrel:    .byte <-13, 21
kb_gen_x:     .byte 48, 192
kb_bit:       .byte $01, $02
kb_blast:     .byte 15, $80|15
kb_glow:      .byte $27, $27, $37, $27
kb_shk_x:     .byte 0, 2, 0, 1
kb_shk_y:     .byte 0, 1, 2, 0
kb_bob:       .byte 0, 1, 2, 1

kb_col_l:     .byte <-16, <-8, 0
kb_col_r:     .byte 24, 16, 8
kb_ag_l:      .byte KB_AG_X, KB_AG_X+8
kb_ag_r:      .byte KB_AG_X+24, KB_AG_X+16
kb_ward_x:    .byte 36, 31, 19, 4, <-11, <-23, <-28, <-23, <-11, 4, 19, 31
kb_ward_y:    .byte 64, 76, 85, 88, 85, 76, 64, 52, 43, 40, 43, 52

kb_boom_fr:   .byte KS_BOOM+3, KS_BOOM+2, KS_BOOM+1, KS_BOOM
kb_die_ph:    .byte 0, 5, 11
kb_die_x:     .byte 8, <-10, 26, 2, 18, <-4, 30, 10
kb_die_y:     .byte 66, 58, 74, 82, 54, 78, 62, 50

MSG_KOPEN = 1
MSG_KDEAD = 5
kb_msg_lo:    .byte <kb_m0, <kb_m1, <kb_m2, <kb_m3, <kb_m4, <kb_m5
kb_msg_hi:    .byte >kb_m0, >kb_m1, >kb_m2, >kb_m3, >kb_m4, >kb_m5
;                    0123456789012345678901234567
kb_m0:        .byte "SMASH BOTH SHIELD GENERATORS"
kb_m1:        .byte "SHIELD DOWN! OPEN FIRE!     "
kb_m2:        .byte "MORTARS INCOMING! MOVE!     "
kb_m3:        .byte "KRAAL IS ENRAGED! DODGE!    "
kb_m4:        .byte "AEGIS IS HERE! FINISH HIM!  "
kb_m5:        .byte "THE IRON BASTION FALLS!     "
