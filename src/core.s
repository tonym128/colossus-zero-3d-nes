; =====================================================================
; COLOSSUS ZERO 3D — Unified MMC5 Fixed Core Engine ($C000-$FFFF)
; Supports BOTH:
;   - 2D Mode (ow3d_active=0): Intro, Title, Sound Test, All 9 Bosses, Dossier, Ending
;   - 3D Mode (ow3d_active=1): Zero-Flicker 9-Biome MMC5 ExGrafix 3D Overworld!
; =====================================================================

.segment "HEADER"
    .byte "NES", $1A
    .byte 64            ; 64 x 16 KiB = 1024 KiB PRG-ROM
    .byte 128           ; 128 x 8 KiB = 1024 KiB CHR-ROM (4 x 256 KiB quarters!)
    .byte $52           ; Mapper 5 (MMC5) lo=$50 | Battery WRAM $02
    .byte $00           ; Mapper 5 hi=$00
    .byte 0,0,0,0,0,0,0,0

.segment "CODE"

; ---------------------------------------------------------------------
; RESET
; ---------------------------------------------------------------------
reset:
    sei
    cld
    ldx #$40
    stx APU_FRAME       ; disable APU frame IRQ
    ldx #$FF
    txs
    inx                 ; X = 0
    stx PPUCTRL
    stx PPUMASK
    stx $4010           ; disable DMC IRQ
    stx MMC5_IRQ_STAT   ; disable MMC5 IRQ

    ; Wait 2 VBlanks for PPU warm-up
@vb1:
    bit PPUSTATUS
    bpl @vb1
@vb2:
    bit PPUSTATUS
    bpl @vb2

    ; Initialize MMC5 Hardware Configuration
    lda #$03
    sta MMC5_PRG_MODE   ; 4 x 8 KiB PRG banks ($8000,$A000,$C000,$E000)
    sta MMC5_CHR_MODE   ; 8 x 1 KiB CHR banks
    lda #$02
    sta MMC5_RAM_PRO1   ; unlock 8 KiB WRAM ($6000-$7FFF)
    lda #$01
    sta MMC5_RAM_PRO2
    lda #$00
    sta MMC5_PRG_RAM    ; WRAM bank 0
    sta MMC5_EX_MODE    ; 2D normal mode during boot
    lda #$44
    sta MMC5_NT_MAP     ; Vertical mirroring ($2000=NT0, $2400=NT1)

    ; Lock Fixed Banks $C000 = BANK 126 & $E000 = BANK 127!
    lda #($80 | BANK_FIXED_C000)
    sta MMC5_PRG_C000
    lda #BANK_FIXED_E000
    sta MMC5_PRG_E000

    ; Clear Zero Page & RAM ($0000-$07FF)
    lda #$00
    tax
@clr_ram:
    sta $0000,x
    sta $0100,x
    sta $0300,x
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $0700,x
    lda #$FF
    sta oam_buf,x
    lda #$00
    inx
    bne @clr_ram

    ; Seed RNG
    lda #$A7
    sta rng_lo
    lda #$3D
    sta rng_hi

    ; Map initial PRG banks
    lda #BANK_CINEMA
    jsr bank_select_8000
    lda #BANK_MANGA1
    jsr bank_select_A000

    ; Init 10-track 2A03 Audio Driver
    jsr call_audio_init

    ; Map Quarter 3 2D Font + Cinema Sprites
    jsr mmc5_set_2d_cinema_chr

    ; Default 2D PPUCTRL: NMI on, 8x8 sprites, BG=$0000, SPR=$1000
    lda #$88
    sta ppu_ctrl_val
    lda #$00
    sta ppu_mask_val
    sta PPUMASK
    lda ppu_ctrl_val
    sta PPUCTRL
    cli

    ; Start in Manga Intro state (100% authentic Colossus Zero flow!)
    lda #STATE_INTRO
    sta game_state
    lda #$00
    sta sub_state
    jsr call_cinema_init_intro

; ---------------------------------------------------------------------
; MAIN LOOP (Dispatches all 9 Colossus Zero Game States!)
; ---------------------------------------------------------------------
main_loop:
    jsr read_joypad
    jsr rng_next
    jsr clear_oam

    lda game_state
    cmp #STATE_INTRO
    bne @chk_title
    jsr call_cinema_tick_intro
    jmp @frame_done

@chk_title:
    cmp #STATE_TITLE
    bne @chk_snd
    jsr call_cinema_tick_title
    jmp @frame_done

@chk_snd:
    cmp #STATE_SOUNDTEST
    bne @chk_ow
    jsr call_cinema_tick_soundtest
    jmp @frame_done

@chk_ow:
    cmp #STATE_OVERWORLD
    bne @chk_cutin
    jsr call_ow_tick
    jmp @frame_done

@chk_cutin:
    cmp #STATE_BOSS_CUTIN
    bne @chk_plat
    jsr call_cinema_tick_boss_cutin
    jmp @frame_done

@chk_plat:
    cmp #STATE_PLATFORMER
    bne @chk_vic
    jsr call_active_boss_tick
    jmp @frame_done

@chk_vic:
    cmp #STATE_BOSS_VICTORY
    bne @chk_dos
    jsr call_cinema_tick_boss_victory
    jmp @frame_done

@chk_dos:
    cmp #STATE_DOSSIER
    bne @chk_end
    jsr call_cinema_tick_dossier
    jmp @frame_done

@chk_end:
    cmp #STATE_ENDING
    bne @chk_bsel
    jsr call_cinema_tick_ending
    jmp @frame_done

@chk_bsel:
    cmp #STATE_BOSS_SELECT
    bne @gameover
    jsr call_cinema_tick_boss_select
    jmp @frame_done

@gameover:
    jsr call_cinema_tick_gameover

@frame_done:
    jsr wait_frame
    ; If Sprite-0 HUD split is enabled (Boss 1 512px Quarry Arena), run Sprite-0 split!
    lda hud_split_en
    beq @no_split
    jsr do_sprite0_split
@no_split:
    jmp main_loop

; ---------------------------------------------------------------------
; SPRITE-0 HUD SPLIT (Used by Boss 1: FERRO-MAW 512px Quarry Arena)
; ---------------------------------------------------------------------
do_sprite0_split:
    ldx #$00
@w_clr:
    bit PPUSTATUS
    bvc @w_set_init
    dex
    bne @w_clr
    rts
@w_set_init:
    ldy #40
@w_set_o:
    ldx #$00
@w_set_i:
    bit PPUSTATUS
    bvs @do_scroll
    dex
    bne @w_set_i
    dey
    bne @w_set_o
    rts
@do_scroll:
    nop
    nop
    nop
    nop
    lda cam_x
    sta PPUSCROLL
    lda #$00
    sta PPUSCROLL
    rts

wait_frame:
    lda #$01
    sta nmi_ready
@loop:
    lda nmi_ready
    bne @loop
    rts

; ---------------------------------------------------------------------
; MMC5 DUAL-MODE NMI HANDLER (2D Cinema/Bosses vs Zero-Flicker 3D Overworld!)
; ---------------------------------------------------------------------
nmi:
    pha
    txa
    pha
    tya
    pha

    lda ow3d_active
    jne nmi_3d_overworld

    ; === 2D MODE NMI (Intro, Title, Sound Test, Bosses 1..9, Dossier, Ending) ===
    lda nmi_ready
    jeq nmi_ppu_end

    ; 1. OAM DMA
    lda #$00
    sta OAMADDR
    lda #>oam_buf
    sta OAMDMA

    ; 2. Palette upload if dirty
    lda pal_dirty
    beq @no_pal2d
    lda PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #$00
@p2_lp:
    lda pal_buf,x
    sta PPUDATA
    inx
    cpx #32
    bne @p2_lp
    lda #$00
    sta pal_dirty
@no_pal2d:

    ; 3. Drain 2D VRAM Update Queue
    lda vram_len
    beq @no_vram2d
    ldx #$00
@vq_pkt:
    lda vram_buf,x
    beq @vq_done
    sta PPUADDR
    inx
    lda vram_buf,x
    sta PPUADDR
    inx
    ldy vram_buf,x
    inx
@vq_copy:
    lda vram_buf,x
    sta PPUDATA
    inx
    dey
    bne @vq_copy
    jmp @vq_pkt
@vq_done:
    lda #$00
    sta vram_len
    sta vram_buf
@no_vram2d:

    ; 4. Restore 2D Scroll & PPUCTRL/PPUMASK
    lda PPUSTATUS
    lda scroll_x
    sta PPUSCROLL
    lda scroll_y
    sta PPUSCROLL
    lda ppu_ctrl_val
    sta PPUCTRL
    lda ppu_mask_val
    sta PPUMASK

    lda #$00
    sta nmi_ready
    jmp nmi_ppu_end

    ; === 3D OVERWORLD MODE NMI (Zero-Flicker Atomic ExRAM+NT + Scroll Latch!) ===
nmi_3d_overworld:
    ; --- Cinematic camera: rows are flushed by the IRQ, only latch state here ---
    lda cine_mode
    jeq @normal3d
    lda cine_oam
    beq @c_no_oam
    lda #$00
    sta cine_oam
    sta OAMADDR
    lda #>oam_buf
    sta OAMDMA
    lda #$03
    sta MMC5_CHR_HI
    lda spr_bank_mech
    sta MMC5_CHR_SP0
    lda spr_bank_pilot
    sta MMC5_CHR_SP1
    lda spr_bank_h0
    sta MMC5_CHR_SP2
    lda spr_bank_h1
    sta MMC5_CHR_SP3
    lda spr_bank_h2
    sta MMC5_CHR_SP4
    lda cur_chr_chunk
    sta MMC5_CHR_HI
@c_no_oam:
    lda pal_dirty
    beq @c_no_pal
    lda #$44
    sta MMC5_NT_MAP
    lda PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    sta pal_dirty
    tax
@c_pal:
    lda pal_buf,x
    sta PPUDATA
    inx
    cpx #32
    bne @c_pal
@c_no_pal:
    lda cine_latch
    beq @c_no_sc
    lda next_ppu_sx
    sta ppu_sx
    lda next_ppu_sy
    sta ppu_sy
    lda next_split_v
    sta split_v_lo
@c_no_sc:
    lda #$00
    sta cine_latch
    sta nmi_ready
    jmp @rearm_3d

@normal3d:
    lda nmi_ready
    jeq @rearm_3d

    ; Atomic handshake: if tile streaming pending, only proceed if SL-224 flushed ExRAM!
    lda stream_rows_n
    ora stream_col_en
    beq @v3_go
    lda ex_flushed
    jeq @rearm_3d

@v3_go:
    lda #$00
    sta ex_flushed

    ; 1. OAM DMA + Latch Dynamic 3D Scaled Sprite CHR Banks cleanly in VBlank!
    lda #$00
    sta OAMADDR
    lda #>oam_buf
    sta OAMDMA

    lda #$03            ; Quarter 3 = 3D Sprites & HUD Font!
    sta MMC5_CHR_HI
    lda spr_bank_mech
    sta MMC5_CHR_SP0
    lda spr_bank_pilot
    sta MMC5_CHR_SP1
    lda spr_bank_h0
    sta MMC5_CHR_SP2
    lda spr_bank_h1
    sta MMC5_CHR_SP3
    lda spr_bank_h2
    sta MMC5_CHR_SP4
    lda #CHR_3D_FX
    sta MMC5_CHR_SP7
    lda cur_chr_chunk   ; Restore current biome's 3D ExGrafix Quarter (0, 1, or 2)!
    sta MMC5_CHR_HI

    ; Vertical mirroring during VBlank ($2000=NT0 3D, $2400=NT1 HUD)
    lda #$44
    sta MMC5_NT_MAP

    ; 2. Palette upload if dirty
    lda pal_dirty
    beq @no_pal3d
    lda PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #$00
@p3_lp:
    lda pal_buf,x
    sta PPUDATA
    inx
    cpx #32
    bne @p3_lp
    lda #$00
    sta pal_dirty
@no_pal3d:

    lda stream_rows_n
    ora stream_col_en
    pha

    ; 3. Flush 0..3 staged 32-tile NT rows (ExRAM already flushed at SL 224!)
    lda stream_rows_n
    jeq @chk_nt_col3d

    lda PPUSTATUS
    lda row_nt_hi+0
    sta PPUADDR
    lda row_nt_lo+0
    sta PPUADDR
    .repeat 32, i
        lda row_nt_buf+i
        sta PPUDATA
    .endrepeat
    lda stream_rows_n
    cmp #$02
    jcc @rows_done3d

    lda row_nt_hi+1
    sta PPUADDR
    lda row_nt_lo+1
    sta PPUADDR
    .repeat 32, i
        lda row_nt_buf+32+i
        sta PPUDATA
    .endrepeat
    lda stream_rows_n
    cmp #$03
    jcc @rows_done3d

    lda row_nt_hi+2
    sta PPUADDR
    lda row_nt_lo+2
    sta PPUADDR
    .repeat 32, i
        lda row_nt_buf+64+i
        sta PPUDATA
    .endrepeat

@rows_done3d:
    lda #$00
    sta stream_rows_n

@chk_nt_col3d:
    lda stream_col_en
    jeq @chk_hud3d
    lda #$A4            ; +32 vertical increment
    sta PPUCTRL
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda stream_col_ntx
    sta PPUADDR
    .repeat 30, i
        lda col_nt_buf+i
        sta PPUDATA
    .endrepeat
    lda #$A0            ; restore +1 horizontal increment
    sta PPUCTRL
    lda #$00
    sta stream_col_en

@chk_hud3d:
    pla
    bne @fin_3d
    lda hud_dirty
    beq @fin_3d
    lda PPUSTATUS
    lda #$24
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #$00
@uh1:
    lda hud_line1,x
    sta PPUDATA
    inx
    cpx #32
    bne @uh1
    ldx #$00
@uh2:
    lda hud_line2,x
    sta PPUDATA
    inx
    cpx #32
    bne @uh2
    lda #$00
    sta hud_dirty

@fin_3d:
    ; Atomically latch next frame's 2D scroll right alongside OAM & NT/ExRAM!
    lda next_ppu_sx
    sta ppu_sx
    lda next_ppu_sy
    sta ppu_sy
    lda next_split_v
    sta split_v_lo
    lda #$00
    sta nmi_ready

@rearm_3d:
    ; Setup Top HUD (SL 0..22, Normal BG mode using Quarter 3 HUD Font, NT1 $2400)
    lda #$00
    sta MMC5_EX_MODE
    lda #$55
    sta MMC5_NT_MAP
    lda PPUSTATUS
    lda #$00
    sta PPUSCROLL
    sta PPUSCROLL
    lda #$A0            ; NMI on, 8x16 sprites, BG=$0000
    sta PPUCTRL
    lda #$1E            ; Show BG + Sprites
    sta PPUMASK

    ; Arm Zero-Jitter Scanline 22 Split IRQ!
    lda #$00
    sta irq_stage
    lda #22
    sta MMC5_IRQ_LINE
    lda #$80
    sta MMC5_IRQ_STAT

@nmi_audio:
nmi_ppu_end:
    inc frame_lo
    bne @fc_ok
    inc frame_hi
@fc_ok:
    ; Tick 10-Track 2A03 Audio Driver (save/restore $8000 bank atomically!)
    lda cur_bank_8000
    pha
    lda #($80 | BANK_AUDIO)
    sta MMC5_PRG_8000
    jsr audio_tick
    pla
    sta cur_bank_8000
    ora #$80
    sta MMC5_PRG_8000

    pla
    tay
    pla
    tax
    pla
    rti

; ---------------------------------------------------------------------
; MMC5 DUAL SCANLINE IRQ HANDLER (Active ONLY in 3D Overworld!)
;   Stage 0 (SL 22):  Zero-jitter HBlank HUD -> 3D ExGrafix 2D Scroll Split
;   Stage 1 (SL 224): HBlank Cinema Bezel + Atomic ExRAM Row/Col Flush
; ---------------------------------------------------------------------
irq_handler:
    pha
    txa
    pha
    tya
    pha

    lda MMC5_IRQ_STAT   ; acknowledge MMC5 IRQ
    lda ow3d_active
    jeq @irq_exit

    lda irq_stage
    bne @irq_bot

    ; === STAGE 0: EXACT HBLANK SPLIT ON BLACK SCANLINE 22 ===
    ldx #$05
@hb_w:
    dex
    bne @hb_w

    lda #$00
    sta PPUADDR
    lda ppu_sy
    sta PPUSCROLL
    lda ppu_sx
    sta PPUSCROLL

    lda #$01            ; ExGrafix Mode 1
    ldx #$00            ; Single-screen NT0 ($2000)
    ldy split_v_lo      ; Write 4: exact HBlank t -> v latch!
    sta MMC5_EX_MODE
    stx MMC5_NT_MAP
    sty PPUADDR

    lda #$01
    sta irq_stage
    lda irq_bot_line    ; 224, or higher up while the cinematic camera runs
    sta MMC5_IRQ_LINE
    jmp @irq_exit

    ; === STAGE 1: HBLANK BOTTOM BEZEL + ATOMIC EXRAM FLUSH ===
@irq_bot:
    ldx #$0B
@hb_b:
    dex
    bne @hb_b
    lda #$00
    sta PPUMASK
    sta MMC5_IRQ_STAT

    lda cine_mode
    beq @irq_norm
    jsr cine_flush
    jmp @irq_exit
@irq_norm:
    lda nmi_ready
    jeq @irq_exit

    lda #$02
    sta MMC5_EX_MODE    ; ExRAM CPU RAM mode

    lda stream_rows_n
    jeq @ib_col

    lda ptr1
    pha
    lda ptr1+1
    pha
    lda ptr2
    pha
    lda ptr2+1
    pha

    lda #>row_ex_buf
    sta ptr1+1
    lda #<row_ex_buf
    sta ptr1
    ldx #$00
@ib_rlp:
    lda row_ex_lo,x
    sta ptr2
    lda row_ex_hi,x
    sta ptr2+1
    jsr flush_ex_32
    lda ptr1
    clc
    adc #32
    sta ptr1
    bcc @ib_nc
    inc ptr1+1
@ib_nc:
    inx
    cpx stream_rows_n
    bne @ib_rlp

    pla
    sta ptr2+1
    pla
    sta ptr2
    pla
    sta ptr1+1
    pla
    sta ptr1

@ib_col:
    lda stream_col_en
    jeq @ib_done
    ldx stream_col_ntx
    .repeat 30, i
        lda col_ex_buf+i
        sta $5C00 + i * 32,x
    .endrepeat

@ib_done:
    lda #$01
    sta ex_flushed

@irq_exit:
    pla
    tay
    pla
    tax
    pla
    rti

flush_ex_32:
    ldy #$00
    .repeat 32, i
        lda (ptr1),y
        sta (ptr2),y
        .if i < 31
            iny
        .endif
    .endrepeat
    rts

; ---------------------------------------------------------------------
; MMC5 PRG BANKSWITCHING (Drop-in replacement for MMC3 bank_select_*)
; ---------------------------------------------------------------------
bank_select_8000:
    sta cur_bank_8000
    ora #$80
    sta MMC5_PRG_8000
    rts

bank_select_A000:
    sta cur_bank_A000
    ora #$80
    sta MMC5_PRG_A000
    rts

; ---------------------------------------------------------------------
; MMC5 2D CHR-ROM HELPERS (Quarter 3 = $5130 = 3, 8x8 Sprite Mode!)
; ---------------------------------------------------------------------
mmc5_enter_2d_mode:
    lda #$00
    sta ow3d_active
    sta MMC5_IRQ_STAT
    sta MMC5_EX_MODE
    lda #$44
    sta MMC5_NT_MAP     ; Vertical mirroring ($2000+$2400 side-by-side)
    lda #$88
    sta ppu_ctrl_val    ; 8x8 sprites, BG=$0000, SPR=$1000
    lda #$03
    sta MMC5_CHR_HI     ; Quarter 3 = All 2D Manga, Font & Boss CHR!
    rts

; Map 4 consecutive 1KB BG banks starting at A into $5120-$5123 (and $5128-$512B)
mmc5_map_2d_bg_4k:
    tax
    lda #$03
    sta MMC5_CHR_HI
    lda #CHR_2D_FONT        ; tiles $00-$3F are the same font in every set, so one
    sta MMC5_CHR_SP0        ; copy is shared; the freed pages hold the Star Duel art
    sta MMC5_CHR_BG0
    inx
    stx MMC5_CHR_SP1
    stx MMC5_CHR_BG1
    inx
    stx MMC5_CHR_SP2
    stx MMC5_CHR_BG2
    inx
    stx MMC5_CHR_SP3
    stx MMC5_CHR_BG3
    rts

; Map 4 consecutive 1KB SPR banks starting at A into $5124-$5127
mmc5_map_2d_spr_4k:
    tax
    lda #$03
    sta MMC5_CHR_HI
    stx MMC5_CHR_SP4
    inx
    stx MMC5_CHR_SP5
    inx
    stx MMC5_CHR_SP6
    inx
    stx MMC5_CHR_SP7
    rts

; Called by cinema.s load_cinema_sprites (Intro/Title/SoundTest/Dossier/CutIn/Win/Ending)
mmc5_set_2d_cinema_chr:
    jsr mmc5_enter_2d_mode
    lda #CHR_2D_FONT
    jsr mmc5_map_2d_bg_4k
    lda #CHR_2D_CINE_SPR
    jmp mmc5_map_2d_spr_4k

; Called by cinema.s with A = panel_id (0..14)
mmc5_set_2d_panel_chr:
    asl a
    asl a               ; panel_id * 4
    clc
    adc #CHR_2D_PANELS
    jmp mmc5_map_2d_bg_4k

; Called by platformer.s (Boss 1: Ferro-Maw)
mmc5_set_2d_boss1_chr:
    jsr mmc5_enter_2d_mode
    lda #CHR_2D_BOSS1_BG
    jsr mmc5_map_2d_bg_4k
    lda #CHR_2D_BOSS1_SP
    jmp mmc5_map_2d_spr_4k

; Called by ALL Bosses 2..9 (100% drop-in compatible!)
boss_load_shared_chr:
    jsr mmc5_enter_2d_mode
    lda #CHR_2D_BOSS_BG
    jsr mmc5_map_2d_bg_4k
    lda #CHR_2D_BOSS_SP
    jmp mmc5_map_2d_spr_4k

; ---------------------------------------------------------------------
; FAST 6502 LZSS + RLE DECOMPRESSOR (PRG ptr0 -> WRAM ptr1)
; Format:
;   $00             : End
;   $01..$7F        : Copy N literal bytes
;   $80..$BF <val>  : Repeat <val> (c & $3F) + 2 times
;   $C0..$FF <dist> : Copy (c & $3F) + 3 bytes from ptr1 - (dist + 1)
; ---------------------------------------------------------------------
; (cine_hook is called at most once per frame between tokens; it lives in
;  BANK06, which is always mapped here, and preserves ptr0/ptr1)
lzss_to_wram:
@next:
    lda frame_lo
    cmp cine_last
    beq @same
    jsr cine_hook
@same:
    ldy #$00
    lda (ptr0),y
    beq @done
    bmi @hi_tok
    ; --- Literal run of A (1..127) bytes ---
    sta tmp7
    inc ptr0
    bne @l1
    inc ptr0+1
@l1:
    tay
    dey
@lit_lp:
    lda (ptr0),y
    sta (ptr1),y
    dey
    bpl @lit_lp
    lda tmp7
    clc
    adc ptr0
    sta ptr0
    bcc @adv_dst
    inc ptr0+1
    ; --- ptr1 += tmp7 ---
@adv_dst:
    lda tmp7
    clc
    adc ptr1
    sta ptr1
    bcc @next
    inc ptr1+1
    jmp @next
@done:
    rts

@hi_tok:
    cmp #$C0
    bcs @lz_match
    ; --- RLE Repeat: (A & $3F) + 2 copies of next byte ---
    and #$3F
    adc #$02            ; C = 0 from the compare
    sta tmp7
    iny
    lda (ptr0),y
    ldy tmp7
    dey
@rle_lp:
    sta (ptr1),y
    dey
    bpl @rle_lp
@adv_src2:
    lda ptr0
    clc
    adc #$02
    sta ptr0
    bcc @adv_dst
    inc ptr0+1
    jmp @adv_dst

@lz_match:
    ; --- LZ Back-Reference: (A & $3F) + 3 bytes from ptr1 - (dist + 1) ---
    and #$3F
    clc
    adc #$03
    sta tmp7
    tax
    iny
    lda (ptr0),y        ; A = dist - 1; ptr2 = ptr1 + ~A - 256
    eor #$FF
    clc
    adc ptr1
    sta ptr2
    lda ptr1+1
    adc #$FF
    sta ptr2+1
    ldy #$00
@lz_lp:                 ; must copy forwards: source may overlap destination
    lda (ptr2),y
    sta (ptr1),y
    iny
    dex
    bne @lz_lp
    jmp @adv_src2

; ---------------------------------------------------------------------
; CROSS-BANK TRAMPOLINES (100% API-identical to Colossus Zero!)
; ---------------------------------------------------------------------
call_audio_init:
    lda #BANK_AUDIO
    jsr bank_select_8000
    jmp audio_init

call_audio_play_song:
    pha
    lda cur_bank_8000
    pha
    lda #BANK_AUDIO
    jsr bank_select_8000
    tsx
    lda $0102,x
    jsr audio_play_song
    pla
    jsr bank_select_8000
    pla
    rts

call_audio_play_sfx:
    pha
    lda cur_bank_8000
    pha
    lda #BANK_AUDIO
    jsr bank_select_8000
    tsx
    lda $0102,x
    jsr audio_play_sfx
    pla
    jsr bank_select_8000
    pla
    rts

call_cinema_init_intro:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_intro

call_cinema_tick_intro:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_intro

call_cinema_init_title:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_title

call_cinema_tick_title:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_title

call_cinema_init_soundtest:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_soundtest

call_cinema_tick_soundtest:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_soundtest

call_cinema_init_boss_cutin:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_boss_cutin

call_cinema_tick_boss_cutin:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_boss_cutin

call_cinema_init_boss_victory:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_boss_victory

call_cinema_tick_boss_victory:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_boss_victory

call_cinema_init_dossier:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_dossier

call_cinema_tick_dossier:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_dossier

call_cinema_init_ending:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_ending

call_cinema_init_boss_select:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_boss_select

call_cinema_tick_boss_select:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_boss_select

call_cinema_tick_ending:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_ending

; The last life is gone (jump here from the top level of a tick)
game_over:
    lda #STATE_GAMEOVER
    sta game_state
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_init_gameover

call_cinema_tick_gameover:
    lda #BANK_CINEMA
    jsr bank_select_8000
    jmp cinema_tick_gameover

call_ow_init:
    lda #BANK_OVERWORLD
    jsr bank_select_8000
    jmp ow_init

call_ow_tick:
    lda #BANK_OVERWORLD
    jsr bank_select_8000
    jmp ow_tick

call_ow3d_render_sprites:
    lda #BANK_OW3D_SPR
    jsr bank_select_8000
    jsr render_3d_sprites
    lda #BANK_OVERWORLD
    jmp bank_select_8000

call_ow3d_project_point:
    lda #BANK_OW3D_SPR
    jsr bank_select_8000
    jsr project_3d_fast
    lda #BANK_OVERWORLD
    jmp bank_select_8000

; Dynamic 9-Boss Dispatch Table (active_boss_id = 1..9 -> BANK08..BANK16!)
call_plat_init:
call_active_boss_init:
    ldx active_boss_id
    cpx #$01
    bcc @bi_def
    cpx #$0A
    bcc @bi_ok
@bi_def:
    ldx #$01
@bi_ok:
    dex
    lda boss_bank_tbl,x
    jsr bank_select_8000
    lda boss_init_lo,x
    sta ptr2
    lda boss_init_hi,x
    sta ptr2+1
    jmp (ptr2)

call_active_boss_tick:
    ldx active_boss_id
    cpx #$01
    bcc @bt_def
    cpx #$0A
    bcc @bt_ok
@bt_def:
    ldx #$01
@bt_ok:
    dex
    lda boss_bank_tbl,x
    jsr bank_select_8000
    lda boss_tick_lo,x
    sta ptr2
    lda boss_tick_hi,x
    sta ptr2+1
    jmp (ptr2)

boss_bank_tbl:
    .byte BANK_BOSS1, BANK_BOSS2, BANK_BOSS3, BANK_BOSS4, BANK_BOSS5
    .byte BANK_BOSS6, BANK_BOSS7, BANK_BOSS8, BANK_BOSS9

boss_init_lo:
    .byte <plat_init, <b2_init, <b3_init, <b4_init, <b5_init
    .byte <b6_init, <b7_init, <b8_init, <b9_init
boss_init_hi:
    .byte >plat_init, >b2_init, >b3_init, >b4_init, >b5_init
    .byte >b6_init, >b7_init, >b8_init, >b9_init

boss_tick_lo:
    .byte <plat_tick, <b2_tick, <b3_tick, <b4_tick, <b5_tick
    .byte <b6_tick, <b7_tick, <b8_tick, <b9_tick
boss_tick_hi:
    .byte >plat_tick, >b2_tick, >b3_tick, >b4_tick, >b5_tick
    .byte >b6_tick, >b7_tick, >b8_tick, >b9_tick

boss_finish_victory:
    lda #$00
    sta hud_split_en
    lda active_boss_id
    cmp #$09
    beq @final_win
    lda #STATE_BOSS_VICTORY
    sta game_state
    jmp call_cinema_init_boss_victory
@final_win:
    lda #$01
    sta final_defeated
    lda #STATE_ENDING
    sta game_state
    jmp call_cinema_init_ending

boss_finish_defeat:
    lda #$00
    sta hud_split_en
    lda boss_select_mode    ; practice costs nothing
    bne @ret_bsel
    dec lives
    jeq game_over
    lda #STATE_OVERWORLD
    sta game_state
    jmp call_ow_init
@ret_bsel:
    lda #STATE_BOSS_SELECT
    sta game_state
    jmp call_cinema_init_boss_select

; ---------------------------------------------------------------------
; PPU, RLE, OAM & JOYPAD HELPERS (Identical API to Colossus Zero!)
; ---------------------------------------------------------------------
ppu_off:
    lda #$00
    sta ow3d_active
    sta MMC5_IRQ_STAT
    sta ppu_mask_val
    jsr wait_frame
    lda #$00
    sta PPUMASK
    sta MMC5_EX_MODE
    lda #$44
    sta MMC5_NT_MAP
    rts

ppu_on:
    lda #$1E
    sta ppu_mask_val
    lda #$01
    sta pal_dirty
    jsr wait_frame
    rts

clear_nametable:
    lda #$20
    jmp clear_nt_hi

clear_nametable_1:
    lda #$24
clear_nt_hi:
    pha
    lda PPUSTATUS
    pla
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldy #$04
    lda #$20
@nt_y:
    ldx #240
@nt_x:
    sta PPUDATA
    dex
    bne @nt_x
    dey
    bne @nt_y
    lda #$00
    ldx #64
@at_lp:
    sta PPUDATA
    dex
    bne @at_lp
    rts

rle_to_ppu:
    ldy #$00
@next:
    lda (ptr0),y
    beq @done
    bmi @run
    tax
    jsr @inc_ptr
@lit_lp:
    lda (ptr0),y
    sta PPUDATA
    jsr @inc_ptr
    dex
    bne @lit_lp
    jmp @next
@run:
    and #$7F
    clc
    adc #$02
    tax
    jsr @inc_ptr
    lda (ptr0),y
    jsr @inc_ptr
@run_lp:
    sta PPUDATA
    dex
    bne @run_lp
    jmp @next
@done:
    rts
@inc_ptr:
    inc ptr0
    bne @ip_ok
    inc ptr0+1
@ip_ok:
    rts

ppu_write_str:
    ldy #$00
@lp:
    lda (ptr0),y
    beq @done
    sta PPUDATA
    iny
    bne @lp
@done:
    rts

vram_queue_byte:
    sta tmp4
    stx tmp2
    sty tmp3
    ldx vram_len
    cpx #90
    bcs @full
    lda tmp2
    sta vram_buf,x
    inx
    lda tmp3
    sta vram_buf,x
    inx
    lda #$01
    sta vram_buf,x
    inx
    lda tmp4
    sta vram_buf,x
    inx
    lda #$00
    sta vram_buf,x
    stx vram_len
@full:
    rts

clear_oam:
    lda #$FF
    ldx #$00
@lp:
    sta oam_buf,x
    inx
    inx
    inx
    inx
    bne @lp
    lda #$00
    sta oam_ptr
    rts

oam_push:
    ldx oam_ptr
    cpx #$FC
    bcs @full
    lda tmp1
    sta oam_buf,x
    inx
    lda tmp2
    sta oam_buf,x
    inx
    lda tmp3
    sta oam_buf,x
    inx
    lda tmp0
    sta oam_buf,x
    inx
    stx oam_ptr
@full:
    rts

oam_push_16x16:
    lda tmp3
    and #$40
    bne @flipped
    jsr oam_push
    lda tmp0
    clc
    adc #$08
    sta tmp0
    inc tmp2
    jsr oam_push
    lda tmp0
    sec
    sbc #$08
    sta tmp0
    lda tmp1
    clc
    adc #$08
    sta tmp1
    inc tmp2
    jsr oam_push
    lda tmp0
    clc
    adc #$08
    sta tmp0
    inc tmp2
    jmp oam_push
@flipped:
    inc tmp2
    jsr oam_push
    lda tmp0
    clc
    adc #$08
    sta tmp0
    dec tmp2
    jsr oam_push
    lda tmp0
    sec
    sbc #$08
    sta tmp0
    lda tmp1
    clc
    adc #$08
    sta tmp1
    inc tmp2
    inc tmp2
    inc tmp2
    jsr oam_push
    lda tmp0
    clc
    adc #$08
    sta tmp0
    dec tmp2
    jmp oam_push

read_joypad:
    lda pad1
    sta pad1_prev
    lda #$01
    sta JOY1
    lda #$00
    sta JOY1
    ldx #$08
@lp:
    lda JOY1
    lsr a
    rol pad1
    dex
    bne @lp
    lda pad1_prev
    eor #$FF
    and pad1
    sta pad1_new
    rts

rng_next:
    lda rng_lo
    asl a
    rol rng_hi
    bcc @no_xor
    eor #$2D
@no_xor:
    sta rng_lo
    rts

; ---------------------------------------------------------------------
; 6502 HARDWARE VECTORS ($FFFA-$FFFF)
; ---------------------------------------------------------------------
.segment "VECTORS"
    .word nmi
    .word reset
    .word irq_handler
