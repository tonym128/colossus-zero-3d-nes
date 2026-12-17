; =====================================================================
; COLOSSUS ZERO — BOSS 7: LEVIATHAN-07 (BANK14 @ $8000)
; Boarding action in three stages, 12 hits each:
;   Stage 1 (36..25): ON ITS BACK. Shoot whichever dorsal lock glows while
;                     the head looms, spits and dives. Then it swallows you.
;   Stage 2 (24..13): THE BELLY. A turbine roams above the wreckage, antibodies
;                     home in (shoot them), and the acid tide floods the floor.
;   Stage 3 (12..1):  THE HEART. It only takes damage while it is open; jump
;                     the twin shockwaves in time with the beat.
; LEFT/RIGHT run  A jump  DOWN drop off a platform  B fire  UP+B fire upward
; Art, stages and tables come from tools/leviathan_art.py.
; =====================================================================

.segment "BANK14"
.include "gen/leviathan_tables.inc"

B7_MAX_HP = 36
LV_FLOOR  = 184             ; Kael's Y on the floor
LV_MOUTH  = 58              ; head's top edge while it looms
LV_BITE   = 150             ; ...and at the bottom of a dive
NHAZ      = 6

ST_PLAY = 0
ST_LEAVE = 1                ; stage cleared, moving on
ST_DEAD  = 3

; --- state (arena RAM; nothing else runs during a boss)
lv        = arena_grid
lk_hp     = lv + 0          ; 3 dorsal locks
lk_open   = lv + 3          ; glowing lock 0..2
lk_tmr    = lv + 4
lv_boomt  = lv + 5          ; blast animation
lv_boomx  = lv + 6
lv_boomy  = lv + 7
hd_x      = lv + 8          ; head, centre X / top Y
hd_y      = lv + 9
hd_st     = lv + 10         ; 0 loom, 1 warn, 2 dive, 3 hold, 4 rise
hd_tmr    = lv + 11
hd_spit   = lv + 12
hd_jaw    = lv + 13
tb_i      = lv + 14         ; turbine step on its path
tb_x      = lv + 15
tb_y      = lv + 16
tb_tmr    = lv + 17
ac_tmr    = lv + 18         ; acid tide clock (two bytes)
ac_tmrh   = lv + 19
ac_row    = lv + 20         ; rows flooded, 0..5
ac_want   = lv + 21
ht_tmr    = lv + 22         ; heartbeat clock
ht_open   = lv + 23
wv_x      = lv + 24         ; shockwave: distance in from both walls, 0 = none
lv_shake  = lv + 25
lv_msg    = lv + 26
lv_msgd   = lv + 27
lv_lockd  = lv + 28         ; locks that need redrawing (bit mask)
lv_dead   = lv + 29
lv_side   = lv + 30
LV_VARS   = 31

b7_init:
    lda #B7_MAX_HP
    sta boss_hp
    lda #$00
    sta boss_phase
    sta boss_state
    sta pl_dir
    lda max_pilot_hp
    bne @ho
    lda #$06
@ho:
    sta pl_hp
    lda #SONG_SKATEPUNK
    jsr call_audio_play_song

lv_load_stage:
    lda #$00
    sta hud_split_en
    sta scroll_x
    sta scroll_y
    jsr ppu_off
    jsr clear_nametable_1
    jsr boss_load_shared_chr
    lda boss_phase
    asl a
    tay
    lda lv_chr_bg,y
    sta MMC5_CHR_SP2
    sta MMC5_CHR_BG2
    lda lv_chr_bg+1,y
    sta MMC5_CHR_SP3
    sta MMC5_CHR_BG3
    lda #LV_CHR_SPR
    sta MMC5_CHR_SP5

    ldx boss_phase
    lda lv_nt_lo,x
    sta ptr0
    lda lv_nt_hi,x
    sta ptr0+1
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$00
    sta PPUADDR
    jsr rle_to_ppu

    lda boss_phase
    asl a
    asl a
    asl a
    asl a
    tax
    ldy #$00
@pal:
    lda lv_pals,x
    sta pal_buf,y
    lda lv_spr_pals,x
    sta pal_buf+16,y
    inx
    iny
    cpy #16
    bne @pal

    lda #$00
    ldx #LV_VARS-1
@cv:
    sta lv,x
    dex
    bpl @cv
    ldx #15
@cd:
    sta dan_act,x
    dex
    bpl @cd
    ldx #$03
@cb:
    sta pb_act,x
    dex
    bpl @cb
    sta boss_state
    sta boss_hit_fl
    sta pl_vy_hi
    sta pl_shoot_cd
    sta pl_anim
    lda #60                 ; a moment to look around
    sta pl_invuln
    lda #$04
    sta lk_hp
    sta lk_hp+1
    sta lk_hp+2
    lda #$02
    sta lk_open
    lda #40
    sta lk_tmr
    sta tb_tmr
    sta ht_tmr
    lda #120
    sta hd_tmr
    lda #90
    sta hd_spit
    lda #200
    sta hd_x
    lda #LV_MOUTH
    sta hd_y
    lda lv_path_x
    sta tb_x
    lda lv_path_y
    sta tb_y
    ldx boss_phase
    lda lv_start_x,x
    sta pl_x_lo
    lda #LV_FLOOR
    sta pl_y
    lda #$01
    sta pl_ground
    sta hud_dirty
    sta lv_msgd
    stx lv_msg              ; messages 0..2 open the stages
    jmp ppu_on

; =====================================================================
; FRAME TICK
; =====================================================================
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
    lda lv_boomt
    beq @nk
    dec lv_boomt
@nk:
    ldy #$00
    lda lv_shake
    beq @sh
    dec lv_shake
    and #$03
    tay
@sh:
    lda lv_shk_x,y
    sta scroll_x
    lda lv_shk_y,y
    sta scroll_y

    lda boss_state
    beq @play
    cmp #ST_LEAVE
    beq @leave
    ; --- The heart bursts
    dec boss_tmr
    bne @dd
    lda #$00
    sta scroll_x
    sta scroll_y
    jmp boss_finish_victory
@dd:
    lda boss_tmr
    and #$07
    bne @draw
    tax
    jsr rng_next
    and #$3F
    clc
    adc #96
    sta lv_boomx
    lda rng_hi
    and #$1F
    adc #60
    sta lv_boomy
    lda #15
    sta lv_boomt
    lda #$06
    sta lv_shake
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
    jmp @draw

@leave:
    jsr lv_exit
    dec boss_tmr
    bne @draw
    inc boss_phase
    jmp lv_load_stage

@play:
    jsr lv_player
    lda boss_phase
    bne @s1
    jsr lv_back
    jmp @mv
@s1:
    cmp #$01
    bne @s2
    jsr lv_belly
    jmp @mv
@s2:
    jsr lv_heart
@mv:
    jsr lv_shots
    jsr lv_hazards
    lda lv_dead
    beq @draw
    lda #$00                ; leave from here: the exit switches this bank out
    sta scroll_x
    sta scroll_y
    jmp boss_finish_defeat
@draw:
    jsr lv_hud
    jmp lv_draw

; =====================================================================
; KAEL
; =====================================================================
lv_player:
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
    cmp #LV_FLOOR
    bcs @fire
    lda pad1_new
    and #BTN_DOWN
    bne @drop
    jsr lv_on_plat
    bcs @fire
@drop:
    lda pl_y                ; below the platform's landing band
    clc
    adc #10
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
    cmp #LV_FLOOR
    bcs @floor
    jsr lv_on_plat
    bcc @fire
    bcs @land
@floor:
    lda #LV_FLOOR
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
    lda pl_x_lo
    clc
    adc #$04
    sta pb_x_lo,x
    lda pad1
    and #BTN_UP
    beq @hz
    lda #$02                ; 2 = flying up
    sta pb_act,x
    lda pl_y
    sta pb_y,x
    bne @snd
@hz:
    lda #$01                ; 1 = flying sideways
    sta pb_act,x
    lda pl_y
    clc
    adc #$04
    sta pb_y,x
    ldy pl_dir
    lda lv_shot_dx,y
    sta pb_dx,x
@snd:
    lda #SFX_SHOT
    jmp call_audio_play_sfx

; C set and A = standing Y if Kael's feet touch a platform of this stage
lv_on_plat:
    ldx boss_phase
    ldy lv_plat_last,x
@lp:
    cpy #$FF
    beq @no
    lda pl_x_lo
    cmp lv_plat_l,y
    bcc @nx
    cmp lv_plat_r,y
    bcs @nx
    lda pl_y
    sec
    sbc lv_plat_y,y
    cmp #10
    bcs @nx
    lda lv_plat_y,y
    sec
    rts
@nx:
    dey
    tya
    cmp lv_plat_stop,x
    bne @lp
@no:
    clc
    rts

; Kael takes a hit. Preserves X.
lv_hurt:
    lda pl_invuln
    bne @x
    lda boss_state
    bne @x
    lda #50
    sta pl_invuln
    lda #$01
    sta hud_dirty
    dec pl_hp
    bne @ok
    sta lv_dead
@ok:
    txa
    pha
    lda #SFX_DASH
    jsr call_audio_play_sfx
    pla
    tax
@x: rts

; Kael (16x16) touching a box centred on (tmp0, tmp1), half sizes tmp2/tmp3? C set = yes
lv_touch:
    lda pl_x_lo
    clc
    adc #$08
    sec
    sbc tmp0
    bcs @px
    eor #$FF
    adc #$01
@px:
    cmp tmp2
    bcs @no
    lda pl_y
    clc
    adc #$08
    sec
    sbc tmp1
    bcs @py
    eor #$FF
    adc #$01
@py:
    cmp tmp3
    bcs @no
    sec
    rts
@no:
    clc
    rts

; =====================================================================
; STAGE 1: ON ITS BACK
; =====================================================================
lv_back:
    ; --- Locks take turns to glow
    dec lk_tmr
    bne @head
    lda #110
    sta lk_tmr
    ldy #$03
    ldx lk_open
@nx:
    inx
    cpx #$03
    bcc @ok
    ldx #$00
@ok:
    lda lk_hp,x
    bne @pick
    dey
    bne @nx
@pick:
    ldy lk_open
    lda lv_bit,y
    ora lv_bit,x
    ora lv_lockd
    sta lv_lockd
    stx lk_open

@head:
    lda hd_st
    bne @busy
    ; --- Loom: drift over Kael
    lda frame_lo
    and #$01
    beq @spit
    lda pl_x_lo
    clc
    adc #$08
    cmp hd_x
    beq @spit
    bcs @rt
    dec hd_x
    jmp @spit
@rt:
    inc hd_x
@spit:
    lda #$00
    sta hd_jaw
    lda hd_spit
    cmp #12
    bcs @ns
    inc hd_jaw
@ns:
    dec hd_spit
    bne @nd
    lda #84
    sta hd_spit
    lda hd_x
    sta tmp0
    lda #LV_MOUTH+34
    sta tmp1
    jsr lv_aim
@nd:
    dec hd_tmr
    bne @x
    inc hd_st               ; warn
    lda #30
    sta hd_tmr
    lda #SFX_ALARM
    jmp call_audio_play_sfx
@x: rts
@busy:
    ldx #$01
    stx hd_jaw
    cmp #$01
    bne @b2
    dec hd_tmr
    bne @x
    inc hd_st
    rts
@b2:
    cmp #$02
    bne @b3
    lda hd_y
    clc
    adc #$06
    sta hd_y
    cmp #LV_BITE
    bcc @bite
    inc hd_st
    lda #14
    sta hd_tmr
    lda #14
    sta lv_shake
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
    jmp @bite
@b3:
    cmp #$03
    bne @b4
    dec hd_tmr
    bne @bite
    inc hd_st
    rts
@b4:
    ldx #$00
    stx hd_jaw
    lda hd_y
    sec
    sbc #$02
    sta hd_y
    cmp #LV_MOUTH+1
    bcs @bite
    lda #LV_MOUTH
    sta hd_y
    lda #$00
    sta hd_st
    lda #130
    sta hd_tmr
    lda #50
    sta hd_spit
    rts
@bite:
    lda hd_x
    sta tmp0
    lda hd_y
    clc
    adc #20
    sta tmp1
    lda #20
    sta tmp2
    lda #24
    sta tmp3
    jsr lv_touch
    bcc @miss
    jmp lv_hurt
@miss:
    rts

; =====================================================================
; STAGE 2: THE BELLY
; =====================================================================
lv_belly:
    ; --- Turbine rides its figure of eight
    lda frame_lo
    and #$03
    bne @still
    inc tb_i
    lda tb_i
    and #$3F
    sta tb_i
    tax
    lda lv_path_x,x
    sta tb_x
    lda lv_path_y,x
    sta tb_y
@still:
    lda tb_x
    sta tmp0
    lda tb_y
    sta tmp1
    lda #18
    sta tmp2
    sta tmp3
    jsr lv_touch
    bcc @nt
    jsr lv_hurt
@nt:
    dec tb_tmr
    bne @tide
    lda #100
    sta tb_tmr
    ; Release an antibody, three at most
    ldx #$02
@fa:
    lda dan_act,x
    beq @sa
    dex
    bpl @fa
    bmi @tide
@sa:
    lda #$02                ; 2 = antibody
    sta dan_act,x
    lda tb_x
    sta dan_x,x
    lda tb_y
    sta dan_y,x

@tide:
    ; --- Acid: 260 frames low, 60 warning, 170 high
    inc ac_tmr
    bne @t1
    inc ac_tmrh
@t1:
    lda ac_tmrh
    cmp #$01
    bne @burn
    lda ac_tmr
    cmp #$04
    bne @t2
    lda #MSG_ACID
    jsr lv_say
    lda #SFX_ALARM
    jsr call_audio_play_sfx
    jmp @burn
@t2:
    cmp #64
    bne @t3
    lda #$05
    sta ac_want
    jmp @burn
@t3:
    cmp #234
    bne @burn
    lda #$00
    sta ac_want
    sta ac_tmr
    sta ac_tmrh
    lda #$01
    jsr lv_say
@burn:
    ; Kael's feet in the acid? Surface = 200 - 8 * rows
    lda ac_row
    beq @x
    asl a
    asl a
    asl a
    sta tmp0
    lda #LV_FLOOR+4
    sec
    sbc tmp0
    cmp pl_y
    bcs @x
    jmp lv_hurt
@x: rts

; =====================================================================
; STAGE 3: THE HEART
; =====================================================================
lv_heart:
    dec ht_tmr
    bne @run
    lda ht_open
    eor #$01
    sta ht_open
    beq @shut
    lda #52
    sta ht_tmr
    lda #$02
    sta lv_shake
    lda #128                ; a clot aimed at Kael on every beat
    sta tmp0
    lda #112
    sta tmp1
    jsr lv_aim
    jmp @run
@shut:
    ; Thump: shockwaves roll in from both walls. Faster as it weakens.
    lda boss_hp
    asl a
    clc
    adc #40
    sta ht_tmr
    lda #$08
    sta wv_x
    lda #$06
    sta lv_shake
    lda #SFX_EXPLODE
    jsr call_audio_play_sfx
@run:
    ; Beat by swapping the heart's whole tile page
    lda #LV_CHR_HEART
    ldy ht_open
    beq @pg
    lda #LV_CHR_OPEN
@pg:                        ; sprite register last: some emulators fetch sprites
    sta MMC5_CHR_BG3        ; from whichever bank set was written most recently
    sta MMC5_CHR_SP3

    lda wv_x
    beq @x
    clc
    adc #$02
    cmp #122
    bcc @go
    lda #$00
@go:
    sta wv_x
    beq @x
    sta tmp0
    lda #192
    sta tmp1
    lda #$0A
    sta tmp2
    sta tmp3
    jsr lv_touch
    bcs @hit
    lda #$00
    sec
    sbc wv_x
    sta tmp0
    jsr lv_touch
    bcc @x
@hit:
    jmp lv_hurt
@x: rts

; Fire an orb from (tmp0, tmp1) towards Kael
lv_aim:
    ldx #NHAZ-1
@f:
    lda dan_act,x
    beq @s
    dex
    cpx #$02                ; slots 0..2 belong to antibodies
    bne @f
    rts
@s:
    inc dan_act,x
    lda tmp0
    sta dan_x,x
    lda tmp1
    sta dan_y,x
    lda #$02
    sta dan_dy,x
    ldy #$00                ; dx = clamp((Kael - x) / 32)
    lda pl_x_lo
    clc
    adc #$08
    sec
    sbc tmp0
    bcs @r
    eor #$FF
    adc #$01
    iny
@r:
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    cmp #$03
    bcc @c
    lda #$02
@c:
    cpy #$00
    beq @p
    eor #$FF
    clc
    adc #$01
@p:
    sta dan_dx,x
    rts

; =====================================================================
; SHOTS
; =====================================================================
lv_shots:
    ldx #$03
@bl:
    lda pb_act,x
    bne @on
    jmp @bn
@on:
    cmp #$02
    beq @up
    lda pb_x_lo,x
    clc
    adc pb_dx,x
    sta pb_x_lo,x
    cmp #10
    jcc @kill
    cmp #242
    jcs @kill
    bcc @test
@up:
    lda pb_y,x
    sec
    sbc #$05
    sta pb_y,x
    cmp #44
    jcc @kill
@test:
    ; Antibodies and orbs can be shot down
    ldy #NHAZ-1
@hz:
    lda dan_act,y
    cmp #$02
    bne @hn
    lda pb_x_lo,x
    clc
    adc #$0C
    sec
    sbc dan_x,y
    cmp #18
    bcs @hn
    lda pb_y,x
    clc
    adc #$0C
    sec
    sbc dan_y,y
    cmp #18
    bcs @hn
    lda #$00
    sta dan_act,y
    lda dan_x,y
    sta lv_boomx
    lda dan_y,y
    sta lv_boomy
    lda #11
    sta lv_boomt
    lda #SFX_SHIELD
    bne @ksfx
@hn:
    dey
    bmi @solid
    jmp @hz
@solid:
    lda boss_phase
    beq @back
    cmp #$01
    beq @belly
    ; --- Heart: 96..159 x 48..107
    lda pb_x_lo,x
    sec
    sbc #100
    cmp #50
    jcs @bn
    lda pb_y,x
    cmp #100
    jcs @bn
    lda ht_open
    jeq @clank
    lda boss_hit_fl         ; about four hits fit in one opening
    jne @clank
    stx loop_i
    jsr lv_damage
    lda #14
    sta boss_hit_fl
    ldx loop_i
    lda boss_state
    bne @x
    jmp @kill
@clank:
    lda #SFX_SHIELD
@ksfx:
    stx loop_i
    jsr call_audio_play_sfx
    ldx loop_i
@kill:
    lda #$00
    sta pb_act,x
@bn:
    dex
    bmi @x
    jmp @bl
@x: rts
@belly:
    lda pb_x_lo,x
    clc
    adc #20
    sec
    sbc tb_x
    cmp #32
    bcs @bn
    lda pb_y,x
    clc
    adc #20
    sec
    sbc tb_y
    cmp #32
    bcs @bn
@hit:
    stx loop_i
    jsr lv_damage
    ldx loop_i
    lda boss_state
    bne @x                  ; stage over: shots are already gone
    jmp @kill
@back:
    lda pb_y,x
    cmp #170
    bcc @bn
    ldy #$02
@lk:
    lda lk_hp,y
    beq @ln
    lda pb_x_lo,x
    sec
    sbc lv_lock_x,y
    clc
    adc #$04
    cmp #16
    bcs @ln
    cpy lk_open
    bne @clank
    lda lk_hp,y
    sec
    sbc #$01
    sta lk_hp,y
    bne @hit
    ; Lock smashed
    lda lv_bit,y
    ora lv_lockd
    sta lv_lockd
    lda lv_lock_x,y
    clc
    adc #$08
    sta lv_boomx
    lda #LV_FLOOR
    sta lv_boomy
    lda #15
    sta lv_boomt
    lda #14
    sta lv_shake
    lda #$01
    sta lk_tmr              ; next lock lights up at once
    bne @hit
@ln:
    dey
    bpl @lk
    jmp @bn

; One point of damage; every twelfth ends a stage
lv_damage:
    lda #$06
    sta boss_hit_fl
    lda #$01
    sta hud_dirty
    dec boss_hp
    beq @die
    lda boss_hp
    cmp #24
    beq @next
    cmp #12
    beq @next
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx
@next:
    ldy #ST_LEAVE
    lda #80
    bne @clear
@die:
    ldy #ST_DEAD
    lda #110
@clear:
    sty boss_state
    sta boss_tmr
    lda #40
    sta lv_shake
    lda #$00
    ldx #NHAZ-1
@cd:
    sta dan_act,x
    dex
    bpl @cd
    ldx #$03
@cb:
    sta pb_act,x
    dex
    bpl @cb
    sta wv_x
    ldx boss_phase
    lda lv_end_msg,x
    jsr lv_say
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

lv_say:
    sta lv_msg
    lda #$01
    sta lv_msgd
    rts

; Between stages
lv_exit:
    lda boss_phase
    bne @belly
    ; Swallowed: the head opens wide and comes down over Kael
    lda #$01
    sta hd_jaw
    sta hd_st
    lda pl_x_lo
    clc
    adc #$08
    ldx #$04
@hx:
    cmp hd_x
    beq @hy
    bcs @r
    dec hd_x
    dex
    bne @hx
    beq @hy
@r:
    inc hd_x
    dex
    bne @hx
@hy:
    lda boss_tmr
    cmp #44
    bcs @up
    lda hd_y
    cmp #LV_BITE+6
    bcs @x
    adc #$05
    sta hd_y
    rts
@up:
    lda hd_y
    cmp #LV_MOUTH+2
    bcc @x
    sbc #$03
    sta hd_y
@x: rts
@belly:
    ; The turbine tears itself apart
    lda boss_tmr
    and #$0F
    bne @x
    lda tb_x
    sta lv_boomx
    lda tb_y
    sta lv_boomy
    lda #15
    sta lv_boomt
    lda #SFX_EXPLODE
    jmp call_audio_play_sfx

; =====================================================================
; HAZARDS: 1 = orb, 2 = antibody
; =====================================================================
lv_hazards:
    ldx #NHAZ-1
@l:
    lda dan_act,x
    beq @n
    cmp #$02
    beq @cell
    lda dan_x,x
    clc
    adc dan_dx,x
    sta dan_x,x
    cmp #$08
    bcc @k
    cmp #248
    bcs @k
    lda dan_y,x
    clc
    adc dan_dy,x
    sta dan_y,x
    cmp #198
    bcs @k
    lda #$09
    bne @t
@cell:
    txa                     ; they drift, each on its own frame
    eor frame_lo
    and #$01
    bne @cs
    lda pl_x_lo
    clc
    adc #$08
    cmp dan_x,x
    beq @cy
    bcs @cr
    dec dan_x,x
    jmp @cy
@cr:
    inc dan_x,x
@cy:
    lda pl_y
    clc
    adc #$08
    cmp dan_y,x
    beq @cs
    bcs @cd
    dec dan_y,x
    jmp @cs
@cd:
    inc dan_y,x
@cs:
    lda #$0B
@t:
    sta tmp2
    sta tmp3
    lda dan_x,x
    sta tmp0
    lda dan_y,x
    sta tmp1
    jsr lv_touch
    bcc @n
    jsr lv_hurt
@k:
    lda #$00
    sta dan_act,x
@n:
    dex
    bpl @l
    rts

; =====================================================================
; HUD AND TILE UPDATES: one job a frame, so vblank never overruns
; =====================================================================
lv_hud:
    lda vram_len
    beq @free
@x: rts
@free:
    ldx #$00
    lda hud_dirty
    beq @lock
    stx hud_dirty
    lda #$26                ; Kael: 8 pips
    ldy pl_hp
    jsr @bar
    ldy #$00                ; Leviathan: 9 pips of 4
    lda boss_hp
@d4:
    beq @dk
    iny
    sec
    sbc #$04
    bcs @d4
@dk:
    cpy #$09
    bcc @d9
    ldy #$09
@d9:
    lda #$36
    jsr @bar
@end:
    lda #$00
    sta vram_buf,x
    stx vram_len
    rts

@lock:
    lda lv_lockd
    beq @acid
    ldy #$FF
@fl:
    iny
    lda lv_bit,y
    and lv_lockd
    beq @fl
    eor lv_lockd
    sta lv_lockd
    ; Tiles: shut 0..3, open 4..7, broken 8..11
    lda #$08
    sta tmp0
    lda lk_hp,y
    beq @lt
    lda #$00
    cpy lk_open
    bne @ls
    lda #$04
@ls:
    sta tmp0
@lt:
    lda lv_lock_x,y
    lsr a
    lsr a
    lsr a
    sta tmp1
    ldy tmp0
    lda #$C0                ; rows 22 and 23 = $22C0, $22E0
    jsr @pair
    lda #$E0
    jsr @pair
    jmp @end
@pair:
    ora tmp1
    sta vram_buf+1,x
    lda #$22
    sta vram_buf,x
    lda #$02
    sta vram_buf+2,x
    lda lv_lock_t,y
    sta vram_buf+3,x
    lda lv_lock_t+1,y
    sta vram_buf+4,x
    iny
    iny
    txa
    clc
    adc #$05
    tax
    rts

@acid:
    lda boss_phase
    cmp #$01
    bne @msg
    lda ac_row
    cmp ac_want
    beq @msg
    lda frame_lo
    and #$03
    bne @msg
    jmp lv_acid_row

@msg:
    lda lv_msgd
    beq @glow
    lda #$00
    sta lv_msgd
    ldy lv_msg
    lda lv_msg_lo,y
    sta ptr0
    lda lv_msg_hi,y
    sta ptr0+1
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
    jmp @end

@glow:                      ; lock / acid / heart highlight pulses
    lda frame_lo
    and #$07
    bne @gx
    lda frame_lo
    lsr a
    lsr a
    lsr a
    and #$03
    sta tmp0
    lda boss_phase
    asl a
    asl a
    ora tmp0
    tay
    lda lv_glow,y
    sta pal_buf+11
    lda #$01
    sta pal_dirty
@gx:
    rts

; bar at $20xx = A, Y pips lit; 8 pips, or 9 for the boss
@bar:
    sty tmp0
    ldy #$08
    cmp #$36
    bne @b8
    iny
@b8:
    sty tmp1
    pha
    lda #$20
    sta vram_buf,x
    inx
    pla
    sta vram_buf,x
    inx
    lda tmp1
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
    cpy tmp1
    bne @p
    rts

; Flood or drain one row. Row n (1..5) sits at nametable row 25-n.
lv_acid_row:
    lda ac_row
    cmp ac_want
    bcs @drain
    inc ac_row
    ldy ac_row
    jsr @addr
    ldy #$20
@f:
    sty tmp1                ; tiles run 0,1,2,3 as Y counts down from 32
    lda #$00
    sec
    sbc tmp1
    and #$03
    tay
    lda lv_acid_t,y
    sta vram_buf,x
    ldy tmp1
    inx
    dey
    bne @f
    ; the row below turns from surface to body
    ldy ac_row
    dey
    beq @end
    jsr @addr
    ldy #$20
    lda lv_acid_t+4
@b:
    sta vram_buf,x
    inx
    dey
    bne @b
    beq @end
@drain:
    ldy ac_row
    jsr @addr
    lda #$05                ; restore from the stage map: (5 - row) * 32
    sec
    sbc ac_row
    asl a
    asl a
    asl a
    asl a
    asl a
    tay
    lda #$20
    sta tmp1
@r:
    lda lv_gut_rows,y
    sta vram_buf,x
    iny
    inx
    dec tmp1
    bne @r
    dec ac_row
    beq @end
    ldy ac_row              ; new surface
    jsr @addr
    ldy #$20
@s:
    sty tmp1                ; tiles run 0,1,2,3 as Y counts down from 32
    lda #$00
    sec
    sbc tmp1
    and #$03
    tay
    lda lv_acid_t,y
    sta vram_buf,x
    ldy tmp1
    inx
    dey
    bne @s
@end:
    lda #$00
    sta vram_buf,x
    stx vram_len
    rts
@addr:
    lda lv_row_hi-1,y
    sta vram_buf,x
    inx
    lda lv_row_lo-1,y
    sta vram_buf,x
    inx
    lda #$20
    sta vram_buf,x
    inx
    rts

; =====================================================================
; DRAW
; =====================================================================
lv_draw:
    ; --- Kael (gone once he is swallowed)
    lda boss_state
    cmp #ST_LEAVE
    bne @kael
    lda boss_phase
    bne @kael
    lda hd_y
    cmp #LV_BITE-10
    bcs @nokael
@kael:
    lda pl_invuln
    and #$04
    bne @nokael
    lda pl_x_lo
    sta tmp0
    lda pl_y
    sta tmp1
    ldy #$08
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
@nokael:

    ; --- Shots
    ldx #$03
@bl:
    lda pb_act,x
    beq @bn
    ldy #LS_BOLT
    lsr a
    bcc @bu
    iny
@bu:
    sty tmp2
    lda pb_x_lo,x
    sta tmp0
    lda pb_y,x
    sta tmp1
    ldy #$00
    lda pb_dx,x
    bpl @bd
    ldy #$40
@bd:
    sty tmp3
    jsr lv_push
@bn:
    dex
    bpl @bl

    ; --- Blast
    lda lv_boomt
    beq @nob
    lsr a
    lsr a
    tay
    lda lv_boom_fr,y
    sta tmp2
    lda #$03
    ldx lv_boomx
    ldy lv_boomy
    jsr lv_quad
@nob:

    ; --- Hazards
    ldx #NHAZ-1
@hl:
    lda dan_act,x
    beq @hn
    cmp #$02
    beq @cell
    lda dan_x,x
    sec
    sbc #$04
    sta tmp0
    lda dan_y,x
    sec
    sbc #$04
    sta tmp1
    lda frame_lo
    lsr a
    lsr a
    and #$01
    clc
    adc #LS_ORB
    sta tmp2
    lda #$02
    sta tmp3
    jsr lv_push
    jmp @hn
@cell:
    stx loop_i
    lda frame_lo
    lsr a
    lsr a
    lsr a
    and #$01
    clc
    adc #LS_CELL
    sta tmp2
    ldy dan_y,x
    lda dan_x,x
    tax
    lda #$02
    jsr lv_quad
    ldx loop_i
@hn:
    dex
    bpl @hl

    lda boss_phase
    beq @head
    cmp #$01
    bne @wave
    jmp lv_draw_turb
@wave:
    ; --- Shockwaves
    lda wv_x
    beq @wx
    sec
    sbc #$08
    sta tmp0
    lda #LV_FLOOR
    sta tmp1
    lda #LS_WAVE
    sta tmp2
    lda #$01
    sta tmp3
    jsr oam_push_16x16
    lda #$F8
    sec
    sbc wv_x
    sta tmp0
    lda #LV_FLOOR
    sta tmp1
    lda #LS_WAVE
    sta tmp2
    lda #$41
    sta tmp3
    jsr oam_push_16x16
@wx:
    rts

    ; --- Head: 6x5 tiles, right half mirrored, then the neck
@head:
    ldx #LH_F0
    lda hd_jaw
    beq @hj
    ldx #LH_F1
@hj:
    lda #$01
    sta tmp7
    lda hd_st               ; eyes flare before a dive
    cmp #$01
    bne @hp
    lda frame_lo
    and #$04
    beq @hp
    lda #$03
    sta tmp7
@hp:
    lda hd_st
    bne @nobob
    lda frame_lo
    lsr a
    lsr a
    lsr a
    and #$07
    tay
    lda lv_bob,y
@nobob:
    cmp #$05
    bcc @hb
    lda #$00
@hb:
    clc
    adc hd_y
    sta tmp1
    lda #$05
    sta tmp5
@row:
    ldy #$00
@col:
    sty tmp6
    lda lv_head,x
    beq @nc
    sta tmp2
    lda hd_x
    clc
    adc lv_col_l,y
    sta tmp0
    lda tmp7
    sta tmp3
    jsr lv_push
    ldy tmp6
    lda hd_x
    clc
    adc lv_col_r,y
    sta tmp0
    lda tmp7
    ora #$40
    sta tmp3
    jsr lv_push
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
    ; Neck: coils stacked up behind the head, out of the top of the screen
    lda hd_y
    sec
    sbc #$06
@nk:
    cmp #48
    bcc @hx
    sta tmp6
    tay
    lda frame_lo            ; sway
    lsr a
    lsr a
    lsr a
    clc
    adc tmp6
    lsr a
    lsr a
    and #$07
    tax
    lda lv_bob,x
    clc
    adc hd_x
    sec
    sbc #$02
    tax
    lda #LS_NECK
    sta tmp2
    lda #$01
    jsr lv_quad
    lda tmp6
    sec
    sbc #14
    bcs @nk
@hx:
    rts

; 32x32 turbine from a 16x16 quarter (four tiles), two frames
lv_draw_turb:
    lda boss_state
    beq @on
    lda boss_tmr            ; wreck flickers out
    and #$02
    bne @on
    rts
@on:
    lda frame_lo
    lsr a
    lsr a
    and #$01
    asl a
    asl a
    adc #LS_TURB
    sta tmp5
    lda #$01
    ldy boss_hit_fl
    beq @p
    lda #$03
@p:
    sta tmp7
    ldx #15
@l:
    lda tb_x
    clc
    adc lv_tb_dx,x
    sta tmp0
    lda tb_y
    clc
    adc lv_tb_dy,x
    sta tmp1
    lda lv_tb_t,x
    clc
    adc tmp5
    sta tmp2
    lda lv_tb_f,x
    ora tmp7
    sta tmp3
    jsr lv_push
    dex
    bpl @l
    rts

; oam_push that preserves X and leaves tmp0..tmp3 alone
lv_push:
    stx ptr1
    jsr oam_push
    ldx ptr1
    rts

; 16x16 from quarter tile tmp2, palette A, centred on (X, Y)
lv_quad:
    sta tmp4
    txa
    sec
    sbc #$08
    sta tmp0
    tya
    sec
    sbc #$08
    sta tmp1
    lda tmp4
    jsr @one
    lda tmp0
    clc
    adc #$08
    sta tmp0
    lda tmp4
    ora #$40
    jsr @one
    lda tmp1
    clc
    adc #$08
    sta tmp1
    lda tmp4
    ora #$C0
    jsr @one
    lda tmp0
    sec
    sbc #$08
    sta tmp0
    lda tmp4
    ora #$80
@one:
    sta tmp3
    jmp oam_push

; =====================================================================
; DATA
; =====================================================================
lv_nt_lo:     .byte <lv_nt0_rle, <lv_nt1_rle, <lv_nt2_rle
lv_nt_hi:     .byte >lv_nt0_rle, >lv_nt1_rle, >lv_nt2_rle

; Kael | boss | hazards | blasts and hit flash
lv_spr_pals:
    .byte $0F,$01,$21,$30,  $0F,$0C,$2C,$37,  $0F,$0C,$21,$30,  $0F,$16,$28,$30
    .byte $0F,$01,$21,$30,  $0F,$00,$10,$28,  $0F,$0A,$2A,$30,  $0F,$16,$28,$30
    .byte $0F,$01,$21,$30,  $0F,$16,$27,$30,  $0F,$06,$27,$30,  $0F,$16,$28,$30
lv_glow:
    .byte $27, $38, $30, $38
    .byte $2A, $2A, $3A, $2A
    .byte $36, $36, $30, $36

lv_start_x:   .byte 76, 120, 120
lv_shot_dx:   .byte $04, <-4
lv_bit:       .byte $01, $02, $04
lv_lock_x:    .byte 40, 120, 200

; Platforms: stage 2 = entries 0..2, stage 3 = 3..4. Kael's X range and standing Y.
lv_plat_last: .byte $FF, 2, 4
lv_plat_stop: .byte $FF, $FF, 2
lv_plat_l:    .byte 13, 157, 85, 5, 173
lv_plat_r:    .byte 84, 228, 156, 68, 236
lv_plat_y:    .byte 136, 136, 104, 136, 136

lv_row_hi:    .byte $23, $22, $22, $22, $22
lv_row_lo:    .byte $00, $E0, $C0, $A0, $80

lv_shk_x:     .byte 0, 2, 0, 1
lv_shk_y:     .byte 0, 1, 2, 0
lv_bob:       .byte 0, 1, 2, 3, 4, 3, 2, 1
lv_col_l:     .byte <-24, <-16, <-8
lv_col_r:     .byte 16, 8, 0
lv_boom_fr:   .byte LS_BOOM+3, LS_BOOM+2, LS_BOOM+1, LS_BOOM

lv_tb_dx:     .byte <-16, <-8, 0, 8, <-16, <-8, 0, 8, <-16, <-8, 0, 8, <-16, <-8, 0, 8
lv_tb_dy:     .byte <-16, <-16, <-16, <-16, <-8, <-8, <-8, <-8, 0, 0, 0, 0, 8, 8, 8, 8
lv_tb_t:      .byte 0, 1, 1, 0, 2, 3, 3, 2, 2, 3, 3, 2, 0, 1, 1, 0
lv_tb_f:      .byte $00, $00, $40, $40, $00, $00, $40, $40, $80, $80, $C0, $C0, $80, $80, $C0, $C0

MSG_ACID = 3
lv_end_msg:   .byte 4, 5, 6
lv_msg_lo:    .byte <lv_m0, <lv_m1, <lv_m2, <lv_m3, <lv_m4, <lv_m5, <lv_m6
lv_msg_hi:    .byte >lv_m0, >lv_m1, >lv_m2, >lv_m3, >lv_m4, >lv_m5, >lv_m6
;                    0123456789012345678901234567
lv_m0:        .byte "SHOOT THE GLOWING FIN LOCK! "
lv_m1:        .byte "INSIDE! SHOOT THE TURBINE!  "
lv_m2:        .byte "HIT THE HEART WHEN IT OPENS!"
lv_m3:        .byte "ACID RISING! CLIMB! CLIMB!  "
lv_m4:        .byte "IT IS GOING TO SWALLOW YOU! "
lv_m5:        .byte "TURBINE DOWN! GO DEEPER!    "
lv_m6:        .byte "THE ABYSSAL ENGINE STOPS!   "
