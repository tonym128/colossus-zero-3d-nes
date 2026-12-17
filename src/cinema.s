; =====================================================================
; COLOSSUS ZERO — Manga Cinema, 9-Boss Story, Dossier & Ending (BANK00)
; =====================================================================

.segment "BANK00"

; ---------------------------------------------------------------------
; 15 MANGA PANEL DESCRIPTORS:
;   0=Intro1  1=Intro2  2=Intro3  3=Title
;   4=VS Boss1(Ferro-Maw)  5=Victory Aftermath
;   6=VS Boss2(Hydro-Lith) 7=VS Boss3(Monolith-K) 8=VS Boss4(Chitin-Veil)
;   9=VS Boss5(Vex-Osiris) 10=VS Boss6(Solaris)   11=VS Boss7(Leviathan)
;  12=VS Boss8(Kraal)      13=VS Boss9(Zorath-IX) 14=Grand Ending Spread
; ---------------------------------------------------------------------
panel_bank_tbl:
    .byte BANK_MANGA1, BANK_MANGA1, BANK_MANGA2, BANK_MANGA2
    .byte BANK_MANGA3, BANK_MANGA3
    .byte BANK_MANGA4, BANK_MANGA4, BANK_MANGA4
    .byte BANK_MANGA5, BANK_MANGA5, BANK_MANGA5
    .byte BANK_MANGA6, BANK_MANGA6, BANK_MANGA6
    .res 8, BANK_MANGA1     ; victories, panels 15..22
PANEL_VICTORY = 15
.include "gen/victory_pages.inc"

panel_pal_lo:
    .byte <panel_intro1_pal, <panel_intro2_pal, <panel_intro3_pal, <panel_title_pal
    .byte <panel_vs_ferromaw_pal, <panel_victory1_pal
    .byte <panel_vs_hydrolith_pal, <panel_vs_monolithk_pal, <panel_vs_chitinveil_pal
    .byte <panel_vs_vexosiris_pal, <panel_vs_solaris_pal, <panel_vs_leviathan_pal
    .byte <panel_vs_kraal_pal, <panel_vs_zorath_pal, <panel_ending_pal
    .byte <panel_victory1_pal, <panel_victory2_pal, <panel_victory3_pal, <panel_victory4_pal, <panel_victory5_pal, <panel_victory6_pal, <panel_victory7_pal, <panel_victory8_pal
panel_pal_hi:
    .byte >panel_intro1_pal, >panel_intro2_pal, >panel_intro3_pal, >panel_title_pal
    .byte >panel_vs_ferromaw_pal, >panel_victory1_pal
    .byte >panel_vs_hydrolith_pal, >panel_vs_monolithk_pal, >panel_vs_chitinveil_pal
    .byte >panel_vs_vexosiris_pal, >panel_vs_solaris_pal, >panel_vs_leviathan_pal
    .byte >panel_vs_kraal_pal, >panel_vs_zorath_pal, >panel_ending_pal
    .byte >panel_victory1_pal, >panel_victory2_pal, >panel_victory3_pal, >panel_victory4_pal, >panel_victory5_pal, >panel_victory6_pal, >panel_victory7_pal, >panel_victory8_pal

panel_attr_lo:
    .byte <panel_intro1_attr, <panel_intro2_attr, <panel_intro3_attr, <panel_title_attr
    .byte <panel_vs_ferromaw_attr, <panel_victory1_attr
    .byte <panel_vs_hydrolith_attr, <panel_vs_monolithk_attr, <panel_vs_chitinveil_attr
    .byte <panel_vs_vexosiris_attr, <panel_vs_solaris_attr, <panel_vs_leviathan_attr
    .byte <panel_vs_kraal_attr, <panel_vs_zorath_attr, <panel_ending_attr
    .byte <panel_victory1_attr, <panel_victory2_attr, <panel_victory3_attr, <panel_victory4_attr, <panel_victory5_attr, <panel_victory6_attr, <panel_victory7_attr, <panel_victory8_attr
panel_attr_hi:
    .byte >panel_intro1_attr, >panel_intro2_attr, >panel_intro3_attr, >panel_title_attr
    .byte >panel_vs_ferromaw_attr, >panel_victory1_attr
    .byte >panel_vs_hydrolith_attr, >panel_vs_monolithk_attr, >panel_vs_chitinveil_attr
    .byte >panel_vs_vexosiris_attr, >panel_vs_solaris_attr, >panel_vs_leviathan_attr
    .byte >panel_vs_kraal_attr, >panel_vs_zorath_attr, >panel_ending_attr
    .byte >panel_victory1_attr, >panel_victory2_attr, >panel_victory3_attr, >panel_victory4_attr, >panel_victory5_attr, >panel_victory6_attr, >panel_victory7_attr, >panel_victory8_attr

; (Panel CHR tiles live directly in MMC5 CHR-ROM Quarter 3: banks 4 + panel_id*4!)

panel_nt_lo:
    .byte <panel_intro1_nt_rle, <panel_intro2_nt_rle, <panel_intro3_nt_rle, <panel_title_nt_rle
    .byte <panel_vs_ferromaw_nt_rle, <panel_victory1_nt_rle
    .byte <panel_vs_hydrolith_nt_rle, <panel_vs_monolithk_nt_rle, <panel_vs_chitinveil_nt_rle
    .byte <panel_vs_vexosiris_nt_rle, <panel_vs_solaris_nt_rle, <panel_vs_leviathan_nt_rle
    .byte <panel_vs_kraal_nt_rle, <panel_vs_zorath_nt_rle, <panel_ending_nt_rle
    .byte <panel_victory1_nt_rle, <panel_victory2_nt_rle, <panel_victory3_nt_rle, <panel_victory4_nt_rle, <panel_victory5_nt_rle, <panel_victory6_nt_rle, <panel_victory7_nt_rle, <panel_victory8_nt_rle
panel_nt_hi:
    .byte >panel_intro1_nt_rle, >panel_intro2_nt_rle, >panel_intro3_nt_rle, >panel_title_nt_rle
    .byte >panel_vs_ferromaw_nt_rle, >panel_victory1_nt_rle
    .byte >panel_vs_hydrolith_nt_rle, >panel_vs_monolithk_nt_rle, >panel_vs_chitinveil_nt_rle
    .byte >panel_vs_vexosiris_nt_rle, >panel_vs_solaris_nt_rle, >panel_vs_leviathan_nt_rle
    .byte >panel_vs_kraal_nt_rle, >panel_vs_zorath_nt_rle, >panel_ending_nt_rle
    .byte >panel_victory1_nt_rle, >panel_victory2_nt_rle, >panel_victory3_nt_rle, >panel_victory4_nt_rle, >panel_victory5_nt_rle, >panel_victory6_nt_rle, >panel_victory7_nt_rle, >panel_victory8_nt_rle

; Boss ID (1..9) -> Manga Panel ID & Boss Music Track
boss_vs_panel_tbl: .byte 4, 6, 7, 8, 9, 10, 11, 12, 13
boss_song_tbl:     .byte SONG_HARDROCK, SONG_ACIDTECHNO, SONG_PRISM_RAVE, SONG_SKATEPUNK, SONG_PROG_ROCK, SONG_TRANCE_RAVE, SONG_SKATEPUNK, SONG_SPEEDMETAL, SONG_SPEEDMETAL
boss_seal_bit_tbl: .byte $01, $02, $04, $08, $10, $20, $40, $80, $00

; Tight Overarching Story Headers & Dialogues!
intro_hdr_lo: .byte <s_ih0, <s_ih1, <s_ih2
intro_hdr_hi: .byte >s_ih0, >s_ih1, >s_ih2
intro_dlg_lo: .byte <s_id0, <s_id1, <s_id2
intro_dlg_hi: .byte >s_id0, >s_id1, >s_id2

s_ih0: .byte "ACT I // THE EIGHT PILLARS", 0
s_ih1: .byte "ACT II // THE NULL SIGNAL!", 0
s_ih2: .byte "ACT III // LAST RANGER", 0

s_id0: .byte "LONG AGO, EIGHT COLOSSAL", $0A, "PILLARS KEPT VESPERA ALIVE.", $0A, "HALF BEAST. HALF MACHINE.", 0
s_id1: .byte "THEN ZORATH-IX STRUCK!", $0A, "ITS NULL SIGNAL CORRUPTED", $0A, "OUR GUARDIANS INTO MONSTERS.", 0
s_id2: .byte "KAEL: AEGIS SYSTEMS ONLINE!", $0A, "EIGHT SEALS. ONE WARLORD.", $0A, "TIME TO WAKE THIS WORLD UP.", 0

; Boss 1..9 Pre-Fight Manga Showdown Scripts
b_vshdr_lo: .byte <s_vh1,<s_vh2,<s_vh3,<s_vh4,<s_vh5,<s_vh6,<s_vh7,<s_vh8,<s_vh9
b_vshdr_hi: .byte >s_vh1,>s_vh2,>s_vh3,>s_vh4,>s_vh5,>s_vh6,>s_vh7,>s_vh8,>s_vh9
b_vsdlg_lo: .byte <s_vd1,<s_vd2,<s_vd3,<s_vd4,<s_vd5,<s_vd6,<s_vd7,<s_vd8,<s_vd9
b_vsdlg_hi: .byte >s_vd1,>s_vd2,>s_vd3,>s_vd4,>s_vd5,>s_vd6,>s_vd7,>s_vd8,>s_vd9

s_vh1: .byte "COLOSSUS 01 // FERRO-MAW", 0
s_vh2: .byte "COLOSSUS 02 // HYDRO-LITH", 0
s_vh3: .byte "COLOSSUS 03 // MONOLITH-K", 0
s_vh4: .byte "COLOSSUS 04 // CHITIN-VEIL", 0
s_vh5: .byte "COLOSSUS 05 // VEX-OSIRIS", 0
s_vh6: .byte "COLOSSUS 06 // SOLARIS SERAPH", 0
s_vh7: .byte "COLOSSUS 07 // LEVIATHAN-07", 0
s_vh8: .byte "COLOSSUS 08 // ARCHON KRAAL", 0
s_vh9: .byte "FINAL BOSS // ZORATH-IX!", 0

s_vd1: .byte "QUARRY WYRM! ARMORED HEAD!", $0A, "SHATTER TAIL, DROP CRATES,", $0A, "THEN FINISH ITS DRILL HEAD!", 0
s_vd2: .byte "SUNKEN CONDUIT! SHELL SOLID!", $0A, "ROTATE STEAM PIPES [B] TO", $0A, "BLAST ITS GILLS OPEN!", 0
s_vd3: .byte "VOLCANIC KILN! PRISM ORBS!", $0A, "AIM & MATCH 3+ CRYSTAL ORBS", $0A, "TO POP & SHATTER ITS CROWN!", 0
s_vd4: .byte "LOOM QUEEN! HOLD [B], CUT", $0A, "AWAY 80% OF HER SILK. ONE", $0A, "TOUCH MID-CUT IS DEATH!", 0
s_vd5: .byte "PRISM ARCHON! MIRROR SHIELD!", $0A, "TOGGLE PRISMS [B] & BANK", $0A, "LASERS INTO OPEN EYES!", 0
s_vd6: .byte "ORBITAL CHOIR! STAR STORM!", $0A, "GRAZE BULLETS TO CHARGE", $0A, "YOUR CHOIR COUNTER-BEAM!", 0
s_vd7: .byte "ABYSSAL ENGINE! SEA TITAN!", $0A, "BREAK DORSAL LOCKS, DIVE", $0A, "INSIDE & SHATTER ITS HEART!", 0
s_vd8: .byte "KRAAL: KNEEL, RANGER! WHILE", $0A, "MY TWO SHIELD COILS BURN,", $0A, "NOTHING CAN TOUCH ME!", 0
s_vd9: .byte "ZORATH-IX: YOU BROKE MY", $0A, "CAGE! FACE ME IN THE VOID.", $0A, "BEST OF THREE, RANGER!", 0

; Boss 1..8 Victory Lore Revelations (tight Shadow-of-the-Colossus story arc!)
b_winhdr_lo: .byte <s_wh1,<s_wh2,<s_wh3,<s_wh4,<s_wh5,<s_wh6,<s_wh7,<s_wh8
b_winhdr_hi: .byte >s_wh1,>s_wh2,>s_wh3,>s_wh4,>s_wh5,>s_wh6,>s_wh7,>s_wh8
b_windlg_lo: .byte <s_wd1,<s_wd2,<s_wd3,<s_wd4,<s_wd5,<s_wd6,<s_wd7,<s_wd8
b_windlg_hi: .byte >s_wd1,>s_wd2,>s_wd3,>s_wd4,>s_wd5,>s_wd6,>s_wd7,>s_wd8

s_wh1: .byte "SEAL 01 BROKEN // MAG-CLAW!", 0
s_wh2: .byte "SEAL 02 BROKEN // HYDRO-JET!", 0
s_wh3: .byte "SEAL 03 BROKEN // QUAKE HAMMR", 0
s_wh4: .byte "SEAL 04 BROKEN // PLASMA SAW!", 0
s_wh5: .byte "SEAL 05 BROKEN // PRISM RIFLE", 0
s_wh6: .byte "SEAL 06 BROKEN // PHASE SHIFT", 0
s_wh7: .byte "SEAL 07 BROKEN // PULSE ANCHR", 0
s_wh8: .byte "SEAL 08 BROKEN // OVERDRIVE!", 0

s_wd1: .byte "MAG-CLAW CROSSES CHASMS!", $0A, "LOG 01: FERRO-MAW WAS NOT", $0A, "ATTACKING. IT WAS GUARDING.", 0
s_wd2: .byte "HYDRO-JET CROSSES DEEP SEA!", $0A, "LOG 02: THE AQUEDUCT SEALED", $0A, "A POISON BENEATH THE HUB...", 0
s_wd3: .byte "QUAKE HAMMER ACQUIRED!", $0A, "LOG 03: MONOLITH-K BUILT", $0A, "WALLS TO BURY THE CROWN!", 0
s_wd4: .byte "PLASMA CUTTER ACQUIRED!", $0A, "LOG 04: THE QUEEN WOVE A", $0A, "SHIELD AGAINST THE SIGNAL.", 0
s_wd5: .byte "PRISM RIFLE ACQUIRED!", $0A, "VEX-OSIRIS WAS ZORATH'S", $0A, "SCOUT... 3 WARLORDS LEFT.", 0
s_wd6: .byte "PHASE SHIFT ACQUIRED!", $0A, "SERAPH'S CHOIR SILENCED.", $0A, "THE SKY ABOVE HUB CRACKS!", 0
s_wd7: .byte "PULSE ANCHOR ACQUIRED!", $0A, "LOG 07: WHEN ALL 8 FALL,", $0A, "THE UNMAKER WAKES IN HUB!", 0
s_wd8: .byte "ALL 8 SEALS SHATTERED!", $0A, "KRAAL FALLS! THE MONOLITH", $0A, "GATE IN ASHEN HUB IS OPEN!", 0

s_end_hdr: .byte "VESPERA REBORN // FINALE", 0
s_end_dlg: .byte "ZORATH-IX IS NO MORE! AEGIS", $0A, "AND KAEL WATCH GREEN DAWN", $0A, "RISE OVER A FREE WORLD...", 0

str_prompt_intro: .byte "A:NEXT        START:SKIP", 0
str_prompt_boss:  .byte "A/START: ENGAGE COLOSSUS!", 0
str_prompt_win:   .byte "A/START: RETURN TO VESPERA", 0
str_prompt_end:   .byte "THANK YOU FOR PLAYING! [A]", 0
str_prompt_over:  .byte "A/START: BACK TO TITLE", 0

s_over_hdr: .byte "GAME OVER // SIGNAL LOST", 0
s_over_dlg: .byte "KAEL HAS FALLEN. THE SEALS", $0A, "CLOSE AGAIN, AND VESPERA", $0A, "WAITS FOR ANOTHER RANGER...", 0

; ---------------------------------------------------------------------
; SWITCH MMC5 TO 2D CINEMA MODE (Font BG $00..$03 + Cinema SPR $48..$4B)
; ---------------------------------------------------------------------
load_cinema_sprites:
    jmp mmc5_set_2d_cinema_chr

; ---------------------------------------------------------------------
; GENERIC MANGA SCENE LOADER
; Inputs: A = panel_id (0..14), ptr1 = header str ptr, ptr2 = dialogue str ptr,
;         tmp4 = bottom prompt type (0=intro, 1=boss, 2=win, 3=ending)
; ---------------------------------------------------------------------
load_manga_custom:
    sta cine_panel
    lda ptr1
    pha
    lda ptr1+1
    pha
    lda ptr2
    pha
    lda ptr2+1
    pha
    lda tmp4
    pha

    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr load_cinema_sprites

    ldx cine_panel
    lda panel_bank_tbl,x
    jsr bank_select_A000

    ; 1. Map panel CHR tiles from MMC5 CHR-ROM Quarter 3 (instant!)
    lda cine_panel
    cmp #PANEL_VICTORY
    bcs @victory
    jsr mmc5_set_2d_panel_chr
    jmp @chr_ok
@victory:
    lda #$00                ; font, shared tiles, then the panel's two pages
    jsr mmc5_map_2d_bg_4k
    ldx cine_panel
    lda #VIC_COMMON
    sta MMC5_CHR_BG1
    sta MMC5_CHR_SP1
    lda vic_page2-PANEL_VICTORY,x
    sta MMC5_CHR_BG2
    sta MMC5_CHR_SP2
    lda vic_page3-PANEL_VICTORY,x
    sta MMC5_CHR_BG3
    sta MMC5_CHR_SP3
@chr_ok:

    ; 2. Upload 32x16 panel nametable to rows 4..19 ($2080)
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$80
    sta PPUADDR
    ldx cine_panel
    lda panel_nt_lo,x
    sta ptr0
    lda panel_nt_hi,x
    sta ptr0+1
    jsr rle_to_ppu

    ; 3. Upload 32 attribute bytes ($23C8..$23E7) + crisp white text attrs top/bottom
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C8
    sta PPUADDR
    ldx cine_panel
    lda panel_attr_lo,x
    sta ptr0
    lda panel_attr_hi,x
    sta ptr0+1
    ldy #$00
@at_lp:
    lda (ptr0),y
    sta PPUDATA
    iny
    cpy #32
    bne @at_lp

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    lda #$FF
    ldx #$08
@at_t: sta PPUDATA
    dex
    bne @at_t

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$E8
    sta PPUADDR
    lda #$FF
    ldx #24
@at_b: sta PPUDATA
    dex
    bne @at_b

    ; 4. Copy panel palette + crisp box palette 3 + sprite palettes
    ldx cine_panel
    lda panel_pal_lo,x
    sta ptr0
    lda panel_pal_hi,x
    sta ptr0+1
    ldy #$00
@pl: lda (ptr0),y
    sta pal_buf,y
    iny
    cpy #16
    bne @pl
    lda #$0F
    sta pal_buf+12
    lda #$01
    sta pal_buf+13
    lda #$2C
    sta pal_buf+14
    lda #$30
    sta pal_buf+15
    ldy #$00
@sp: lda cinema_spr_pals,y
    sta pal_buf+16,y
    iny
    cpy #16
    bne @sp

    ; Recover prompt type, dialogue ptr, header ptr from stack
    pla
    sta tmp4
    pla
    sta cine_txt_ptr+1
    pla
    sta cine_txt_ptr
    pla
    sta ptr0+1
    pla
    sta ptr0

    ; 5. Top Header Banner (row 2, col 2)
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$42
    sta PPUADDR
    jsr ppu_write_str

    ; 6. Double-lined Manga Dialogue Box
    jsr draw_manga_box

    ; 7. Bottom Prompt (row 27, col 3)
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$63
    sta PPUADDR
    ldx tmp4
    lda pr_lo_tbl,x
    sta ptr0
    lda pr_hi_tbl,x
    sta ptr0+1
    jsr ppu_write_str

    lda #$00
    sta cine_line
    sta cine_col
    sta cine_done
    sta scroll_x
    sta scroll_y
    lda #$03
    sta cine_timer
    jmp ppu_on

pr_lo_tbl: .byte <str_prompt_intro, <str_prompt_boss, <str_prompt_win, <str_prompt_end, <str_prompt_over
pr_hi_tbl: .byte >str_prompt_intro, >str_prompt_boss, >str_prompt_win, >str_prompt_end, >str_prompt_over

cinema_spr_pals:
    .byte $0F,$0C,$2C,$30
    .byte $0F,$06,$16,$30
    .byte $0F,$07,$27,$37
    .byte $0F,$00,$10,$30

draw_manga_box:
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$A1
    sta PPUADDR
    lda #$01
    sta PPUDATA
    lda #$02
    ldx #28
@t: sta PPUDATA
    dex
    bne @t
    lda #$03
    sta PPUDATA
    ldy #$00
@s: lda PPUSTATUS
    lda box_row_hi,y
    sta PPUADDR
    lda box_row_lo,y
    sta PPUADDR
    lda #$04
    sta PPUDATA
    lda #$20
    ldx #28
@sp: sta PPUDATA
    dex
    bne @sp
    lda #$05
    sta PPUDATA
    iny
    cpy #$04
    bne @s
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$41
    sta PPUADDR
    lda #$06
    sta PPUDATA
    lda #$07
    ldx #28
@b: sta PPUDATA
    dex
    bne @b
    lda #$08
    sta PPUDATA
    rts

box_row_hi: .byte $22, $22, $23, $23
box_row_lo: .byte $C1, $E1, $01, $21
tw_row_hi:  .byte $22, $22, $23
tw_row_lo:  .byte $C2, $E2, $02

tick_typewriter:
    lda cine_done
    bne @done
    dec cine_timer
    beq @emit
    rts
@emit:
    lda #$02
    sta cine_timer
    ldy #$00
    lda (cine_txt_ptr),y
    beq @fin
    cmp #$0A
    bne @wr
    inc cine_line
    lda #$00
    sta cine_col
    jmp @inc
@wr:
    pha
    ldx cine_line
    lda tw_row_hi,x
    tax
    ldy cine_line
    lda tw_row_lo,y
    clc
    adc cine_col
    tay
    pla
    pha
    jsr vram_queue_byte
    pla
    cmp #$20
    beq @nb
    lda cine_col
    and #$01
    bne @nb
    lda #SFX_BLIP
    jsr call_audio_play_sfx
@nb:
    inc cine_col
@inc:
    inc cine_txt_ptr
    bne @done
    inc cine_txt_ptr+1
@done:
    rts
@fin:
    lda #$01
    sta cine_done
    rts

draw_manga_overlays:
    lda cine_done
    beq @no_a
    lda frame_lo
    and #$10
    bne @no_a
    lda #232
    sta tmp0
    lda #198
    sta tmp1
    lda #$23
    sta tmp2
    lda #$00
    sta tmp3
    jsr oam_push
@no_a:
    ; Dramatic glint sprite across all manga panels
    lda frame_lo
    and #$10
    beq @g_done
    lda #124
    sta tmp0
    lda #84
    sta tmp1
    lda #$22
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push
@g_done:
    rts

; =====================================================================
; STATE 0: MANGA OVA OPENING INTRO
; =====================================================================
cinema_init_intro:
    lda #SONG_OVERTURE
    jsr call_audio_play_song
    lda #$00
load_intro_idx:
    tax
    lda intro_hdr_lo,x
    sta ptr1
    lda intro_hdr_hi,x
    sta ptr1+1
    lda intro_dlg_lo,x
    sta ptr2
    lda intro_dlg_hi,x
    sta ptr2+1
    lda #$00
    sta tmp4
    txa
    jmp load_manga_custom

cinema_tick_intro:
    jsr tick_typewriter
    jsr draw_manga_overlays
    lda pad1_new
    and #BTN_START
    bne @go_t
    lda pad1_new
    and #BTN_A
    beq @st
    lda #SFX_SELECT
    jsr call_audio_play_sfx
    inc cine_panel
    lda cine_panel
    cmp #$03
    bcs @go_t
    jmp load_intro_idx
@go_t:
    lda #STATE_TITLE
    sta game_state
    jmp cinema_init_title
@st:
    rts

; =====================================================================
; STATE 1: TITLE SCREEN
; =====================================================================
cinema_init_title:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr load_cinema_sprites
    lda #BANK_MANGA2
    jsr bank_select_A000

    ; Map Title panel (#3) CHR tiles from MMC5 CHR-ROM Quarter 3
    lda #$03
    jsr mmc5_set_2d_panel_chr

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$00
    sta PPUADDR
    lda #<panel_title_nt_rle
    sta ptr0
    lda #>panel_title_nt_rle
    sta ptr0+1
    jsr rle_to_ppu

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    ldy #$00
@ta: lda panel_title_attr,y
    sta PPUDATA
    iny
    cpy #40
    bne @ta
    lda #$FF
@tb: sta PPUDATA
    iny
    cpy #64
    bne @tb

    ldy #$00
@tp: lda panel_title_pal,y
    sta pal_buf,y
    iny
    cpy #16
    bne @tp
    lda #$0F
    sta pal_buf+12
    lda #$01
    sta pal_buf+13
    lda #$2C
    sta pal_buf+14
    lda #$30
    sta pal_buf+15
    ldy #$00
@ts: lda cinema_spr_pals,y
    sta pal_buf+16,y
    iny
    cpy #16
    bne @ts

    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$65
    sta PPUADDR
    lda #<str_title_sub
    sta ptr0
    lda #>str_title_sub
    sta ptr0+1
    jsr ppu_write_str

    ; 3-item Title Start Menu: NEW QUEST (row 21), BOSS SELECT (row 23), SOUND TEST (row 25)
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$AB
    sta PPUADDR
    lda #<str_menu_new
    sta ptr0
    lda #>str_menu_new
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$EB
    sta PPUADDR
    lda #<str_menu_boss
    sta ptr0
    lda #>str_menu_boss
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$2B
    sta PPUADDR
    lda #<str_menu_snd
    sta ptr0
    lda #>str_menu_snd
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$65
    sta PPUADDR
    lda #<str_title_foot
    sta ptr0
    lda #>str_title_foot
    sta ptr0+1
    jsr ppu_write_str

    lda #$00
    sta menu_cursor
    sta boss_select_mode
    sta scroll_x
    lda #48
    sta cine_pan_y
    sta scroll_y
    jmp ppu_on

str_title_sub:  .byte "NINE SEALS OF VESPERA", 0
str_menu_new:   .byte "NEW QUEST", 0
str_menu_boss:  .byte "BOSS SELECT", 0
str_menu_snd:   .byte "SOUND TEST", 0
str_title_foot: .byte "9 COLOSSI // 10 TRACKS", 0
title_cur_y:    .byte 167, 183, 199

cinema_tick_title:
    lda cine_pan_y
    beq @ok
    dec cine_pan_y
    dec cine_pan_y
    lda cine_pan_y
    sta scroll_y
    rts
@ok:
    lda #74
    sta tmp0
    ldx menu_cursor
    lda title_cur_y,x
    sta tmp1
    lda #$23
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push

    lda pad1_new
    and #(BTN_DOWN | BTN_SELECT)
    beq @cu
    inc menu_cursor
    lda menu_cursor
    cmp #$03
    bcc @smv
    lda #$00
    sta menu_cursor
    jmp @smv
@cu:
    lda pad1_new
    and #BTN_UP
    beq @cf
    dec menu_cursor
    bpl @smv
    lda #$02
    sta menu_cursor
@smv:
    lda #SFX_MOVE
    jsr call_audio_play_sfx
@cf:
    lda pad1_new
    and #(BTN_START | BTN_A)
    beq @dn
    lda #SFX_SELECT
    jsr call_audio_play_sfx
    lda menu_cursor
    beq @gn
    cmp #$01
    beq @gb
    lda #STATE_SOUNDTEST
    sta game_state
    jmp cinema_init_soundtest
@gb:
    lda #STATE_BOSS_SELECT
    sta game_state
    jmp cinema_init_boss_select
@gn:
    lda #$00
    sta boss_select_mode
    sta ow_inited
    sta seals_broken
    sta final_defeated
    sta modules_owned
    sta shrine_flags
    lda #STATE_OVERWORLD
    sta game_state
    jmp call_ow_init
@dn:
    rts

; =====================================================================
; STATE 2: 10-TRACK MULTI-GENRE SOUND TEST
; =====================================================================
cinema_init_soundtest:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr load_cinema_sprites

    ldy #$00
@sp: lda st_pals,y
    sta pal_buf,y
    iny
    cpy #16
    bne @sp
    ldy #$00
@ss: lda cinema_spr_pals,y
    sta pal_buf+16,y
    iny
    cpy #16
    bne @ss

    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$45
    sta PPUADDR
    lda #<str_st_hdr
    sta ptr0
    lda #>str_st_hdr
    sta ptr0+1
    jsr ppu_write_str

    ; Print all 10 tracks cleanly (rows 5..23, 2 rows apart? 10 tracks = rows 5,7,9.. -> compact 1-row spacing rows 5..14!)
    ldy #$00
@ll:
    lda PPUSTATUS
    lda st_rhi,y
    sta PPUADDR
    lda st_rlo,y
    sta PPUADDR
    lda st_slo,y
    sta ptr0
    lda st_shi,y
    sta ptr0+1
    tya
    pha
    jsr ppu_write_str
    pla
    tay
    iny
    cpy #10
    bne @ll

    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$C6
    sta PPUADDR
    lda #<str_st_eq
    sta ptr0
    lda #>str_st_eq
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$44
    sta PPUADDR
    lda #<str_st_foot
    sta ptr0
    lda #>str_st_foot
    sta ptr0+1
    jsr ppu_write_str

    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$E8
    sta PPUADDR
    lda #$55
    ldx #$08
@ea: sta PPUDATA
    dex
    bne @ea

    lda #$00
    sta snd_cursor
    sta scroll_x
    sta scroll_y
    jsr call_audio_play_song
    jmp ppu_on

st_pals:
    .byte $0F,$01,$2C,$30,  $0F,$06,$27,$30,  $0F,$0A,$2A,$30,  $0F,$01,$2C,$30

str_st_hdr:  .byte "COLOSSUS ZERO SOUND TEST", 0
str_st_eq:   .byte "SQ1   SQ2   TRI   NOI", 0
str_st_foot: .byte "A:PLAY  B/START:TITLE", 0

st_rhi: .byte $20,$20,$20,$21,$21,$21,$21,$21,$21,$21
st_rlo: .byte $A4,$C4,$E4,$04,$24,$44,$64,$84,$A4,$C4
st_cy:  .byte 39, 47, 55, 63, 71, 79, 87, 95, 103, 111

st_slo: .byte <st0,<st1,<st2,<st3,<st4,<st5,<st6,<st7,<st8,<st9
st_shi: .byte >st0,>st1,>st2,>st3,>st4,>st5,>st6,>st7,>st8,>st9
st0: .byte "01 OVERTURE   [ORCHESTRAL]",0
st1: .byte "02 MARCH IRON [ORCHESTRAL]",0
st2: .byte "03 IRON JAW   [HARD ROCK] ",0
st3: .byte "04 VALVE 303  [ACID TECH] ",0
st4: .byte "05 SILK RIOT  [SKATE PUNK]",0
st5: .byte "06 SEAL BROKE [FANFARE]   ",0
st6: .byte "07 PRISM-KILN [HYPER TECH]",0
st7: .byte "08 MIRAGE 7   [PROG ROCK] ",0
st8: .byte "09 CELESTIAL  [TRANCE]    ",0
st9: .byte "10 REQUIEM    [SPEED MTL] ",0

eq_ppu_lo: .byte $A7, $AD, $B3, $B9

cinema_tick_soundtest:
    lda #18
    sta tmp0
    ldx snd_cursor
    lda st_cy,x
    sta tmp1
    lda #$23
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push

    ldx #$00
@eq: lda aud_ch_meter,x
    and #$07
    clc
    adc #$10
    sta tmp0
    txa
    pha
    lda eq_ppu_lo,x
    tay
    ldx #$22
    lda tmp0
    jsr vram_queue_byte
    pla
    tax
    inx
    cpx #$04
    bne @eq

    lda pad1_new
    and #BTN_DOWN
    beq @cu
    inc snd_cursor
    lda snd_cursor
    cmp #10
    bcc @mv
    lda #$00
    sta snd_cursor
    jmp @mv
@cu:
    lda pad1_new
    and #BTN_UP
    beq @cp
    dec snd_cursor
    bpl @mv
    lda #$09
    sta snd_cursor
@mv:
    lda #SFX_MOVE
    jsr call_audio_play_sfx
@cp:
    lda pad1_new
    and #BTN_A
    beq @ce
    lda snd_cursor
    jsr call_audio_play_song
@ce:
    lda pad1_new
    and #(BTN_B | BTN_START)
    beq @dn
    lda #SONG_OVERTURE
    jsr call_audio_play_song
    lda #STATE_TITLE
    sta game_state
    jmp cinema_init_title
@dn:
    rts

; =====================================================================
; STATE 4: BOSS 1..9 MANGA SHOWDOWN CUT-IN
; =====================================================================
cinema_init_boss_cutin:
    ldx active_boss_id
    dex                 ; 0..8
    lda boss_song_tbl,x
    jsr call_audio_play_song
    lda #14
    sta sub_state       ; 14 frames of manga impact screen-shake!
    ldx active_boss_id
    dex
    lda b_vshdr_lo,x
    sta ptr1
    lda b_vshdr_hi,x
    sta ptr1+1
    lda b_vsdlg_lo,x
    sta ptr2
    lda b_vsdlg_hi,x
    sta ptr2+1
    lda #$01            ; prompt = "A/START: ENGAGE COLOSSUS!"
    sta tmp4
    lda boss_vs_panel_tbl,x
    jmp load_manga_custom

cinema_tick_boss_cutin:
    lda sub_state
    beq @ns
    dec sub_state
    and #$02
    beq @sl
    lda #$03
    sta scroll_x
    jmp @ns
@sl:
    lda #$00
    sta scroll_x
@ns:
    jsr tick_typewriter
    jsr draw_manga_overlays
    lda pad1_new
    and #(BTN_A | BTN_START)
    beq @cb
    lda #$00
    sta scroll_x
    lda #STATE_PLATFORMER
    sta game_state
    jmp call_active_boss_init
@cb:
    lda pad1_new
    and #BTN_B
    beq @st
    lda #$00
    sta scroll_x
    lda boss_select_mode
    bne @ret_bsel_c
    lda #STATE_OVERWORLD
    sta game_state
    jmp call_ow_init
@ret_bsel_c:
    lda #STATE_BOSS_SELECT
    sta game_state
    jmp cinema_init_boss_select
@st:
    rts

; =====================================================================
; STATE 6: BOSS 1..8 VICTORY AFTERMATH & PERMANENT SEAL RECORDING
; =====================================================================
cinema_init_boss_victory:
    lda #SONG_VICTORY
    jsr call_audio_play_song
    ; Permanently mark this Colossus DEFEATED & unlock its Core Module!
    ldx active_boss_id
    dex                 ; 0..7
    lda boss_seal_bit_tbl,x
    ora seals_broken
    sta seals_broken
    lda boss_seal_bit_tbl,x
    ora modules_owned
    sta modules_owned

    lda b_winhdr_lo,x
    sta ptr1
    lda b_winhdr_hi,x
    sta ptr1+1
    lda b_windlg_lo,x
    sta ptr2
    lda b_windlg_hi,x
    sta ptr2+1
    lda #$02            ; prompt = "A/START: RETURN TO VESPERA"
    sta tmp4
    txa
    clc
    adc #PANEL_VICTORY  ; every Colossus has its own last page
    jmp load_manga_custom

cinema_tick_boss_victory:
    jsr tick_typewriter
    jsr draw_manga_overlays
    lda pad1_new
    and #(BTN_A | BTN_START)
    beq @st
    lda boss_select_mode
    bne @ret_bsel_v
    lda #STATE_OVERWORLD
    sta game_state
    jmp call_ow_init
@ret_bsel_v:
    lda #STATE_BOSS_SELECT
    sta game_state
    jmp cinema_init_boss_select
@st:
    rts

; =====================================================================
; STATE 7: COLOSSUS DOSSIER & DEFEATED MEMORIAL PAGE!
; Shows all 9 Colossi (DEFEATED vs ACTIVE), Acquired Modules, and
; highlights the specific defeated Boss when revisiting its Vault!
; =====================================================================
cinema_init_dossier:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr load_cinema_sprites

    ; Gold/Cyan Dossier Palettes
    ldy #$00
@dp: lda st_pals,y
    sta pal_buf,y
    iny
    cpy #16
    bne @dp
    ldy #$00
@ds: lda cinema_spr_pals,y
    sta pal_buf+16,y
    iny
    cpy #16
    bne @ds

    ; Title Header (row 2)
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$43
    sta PPUADDR
    lda #<str_dos_hdr
    sta ptr0
    lda #>str_dos_hdr
    sta ptr0+1
    jsr ppu_write_str

    ; Print all 9 Colossi rows (rows 5..13 -> 9 lines!)
    ldy #$00
@dl:
    lda PPUSTATUS
    lda dos_rhi,y
    sta PPUADDR
    lda dos_rlo,y
    sta PPUADDR

    ; Seal icon ($0D gold = defeated, $0C dim = active)
    cpy #$08
    beq @chk_b9
    lda boss_seal_bit_tbl,y
    and seals_broken
    bne @is_def
    jmp @is_act
@chk_b9:
    lda final_defeated
    bne @is_def
@is_act:
    lda #$0C
    sta PPUDATA
    lda #$20
    sta PPUDATA
    tya
    pha
    lda dos_name_lo,y
    sta ptr0
    lda dos_name_hi,y
    sta ptr0+1
    jsr ppu_write_str
    pla
    tay
    ; Status tag: [SEALED] for Boss 9 if seals != $FF, else [ACTIVE]
    cpy #$08
    bne @tag_act
    lda seals_broken
    cmp #$FF
    beq @tag_act
    lda #<str_st_lock
    sta ptr0
    lda #>str_st_lock
    sta ptr0+1
    jmp @wr_tag
@tag_act:
    lda #<str_st_act
    sta ptr0
    lda #>str_st_act
    sta ptr0+1
    jmp @wr_tag

@is_def:
    lda #$0D            ; Lit Gold Seal!
    sta PPUDATA
    lda #$20
    sta PPUDATA
    tya
    pha
    lda dos_name_lo,y
    sta ptr0
    lda dos_name_hi,y
    sta ptr0+1
    jsr ppu_write_str
    pla
    tay
    lda #<str_st_def
    sta ptr0
    lda #>str_st_def
    sta ptr0+1

@wr_tag:
    tya
    pha
    jsr ppu_write_str
    pla
    tay
    iny
    cpy #$09
    beq @dl_done
    jmp @dl
@dl_done:

    ; Draw Manga Memorial Box (rows 21..26) showing Focused Boss status!
    jsr draw_manga_box
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$C2
    sta PPUADDR
    lda dossier_focus
    beq @gen_note
    ; Specific defeated boss memorial!
    lda #<str_dos_already
    sta ptr0
    lda #>str_dos_already
    sta ptr0+1
    jsr ppu_write_str
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$E2
    sta PPUADDR
    ldx dossier_focus
    dex
    cpx #$08
    bcs @dos_b9
    lda b_winhdr_lo,x
    sta ptr0
    lda b_winhdr_hi,x
    sta ptr0+1
    jsr ppu_write_str
    jmp @dos_foot
@dos_b9:
    lda #<s_end_hdr
    sta ptr0
    lda #>s_end_hdr
    sta ptr0+1
    jsr ppu_write_str
    jmp @dos_foot
@gen_note:
    lda #<str_dos_gen1
    sta ptr0
    lda #>str_dos_gen1
    sta ptr0+1
    jsr ppu_write_str
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$E2
    sta PPUADDR
    lda #<str_dos_gen2
    sta ptr0
    lda #>str_dos_gen2
    sta ptr0+1
    jsr ppu_write_str

@dos_foot:
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$64
    sta PPUADDR
    lda #<str_dos_foot
    sta ptr0
    lda #>str_dos_foot
    sta ptr0+1
    jsr ppu_write_str

    lda #$00
    sta scroll_x
    sta scroll_y
    jmp ppu_on

str_dos_hdr:     .byte "COLOSSUS SEAL DOSSIER (9)", 0
str_st_def:      .byte " [DEFEATED]", 0
str_st_act:      .byte " [ACTIVE! ]", 0
str_st_lock:     .byte " [LOCKED  ]", 0
str_dos_already: .byte "COLOSSUS ALREADY DEFEATED!", 0
str_dos_gen1:    .byte "BREAK ALL 8 SEALS TO OPEN", 0
str_dos_gen2:    .byte "MONOLITH CROWN IN ASHEN HUB", 0
str_dos_foot:    .byte "A/B/START: BACK TO WORLD", 0

dos_rhi: .byte $20,$20,$20,$21,$21,$21,$21,$21,$21
dos_rlo: .byte $A2,$C2,$E2,$02,$22,$42,$62,$82,$A2
dos_name_lo: .byte <dn1,<dn2,<dn3,<dn4,<dn5,<dn6,<dn7,<dn8,<dn9
dos_name_hi: .byte >dn1,>dn2,>dn3,>dn4,>dn5,>dn6,>dn7,>dn8,>dn9
dn1: .byte "01 FERRO-MAW   ",0
dn2: .byte "02 HYDRO-LITH  ",0
dn3: .byte "03 MONOLITH-K  ",0
dn4: .byte "04 CHITIN-VEIL ",0
dn5: .byte "05 VEX-OSIRIS  ",0
dn6: .byte "06 SOLARIS     ",0
dn7: .byte "07 LEVIATHAN-07",0
dn8: .byte "08 ARCHON KRAAL",0
dn9: .byte "09 ZORATH-IX   ",0

cinema_tick_dossier:
    ; Highlight cursor next to focused boss (if dossier_focus 1..9)
    lda dossier_focus
    beq @no_cur
    sec
    sbc #$01
    asl a
    asl a
    asl a
    clc
    adc #39
    sta tmp1
    lda #$08
    sta tmp0
    lda #$23
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push
@no_cur:
    lda pad1_new
    and #(BTN_A | BTN_B | BTN_START)
    beq @st
    lda #STATE_OVERWORLD
    sta game_state
    jmp call_ow_init
@st:
    rts

; =====================================================================
; STATE 8: GRAND ENDING MANGA SPREAD & LIBERATION OF VESPERA!
; =====================================================================
cinema_init_ending:
    lda #SONG_VICTORY
    jsr call_audio_play_song
    lda #<s_end_hdr
    sta ptr1
    lda #>s_end_hdr
    sta ptr1+1
    lda #<s_end_dlg
    sta ptr2
    lda #>s_end_dlg
    sta ptr2+1
    lda #$03
    sta tmp4
    lda #14             ; Panel 14 = Grand Sunrise Ending Spread!
    jmp load_manga_custom

cinema_init_gameover:
    lda #SONG_OVERTURE
    jsr call_audio_play_song
    lda #<s_over_hdr
    sta ptr1
    lda #>s_over_hdr
    sta ptr1+1
    lda #<s_over_dlg
    sta ptr2
    lda #>s_over_dlg
    sta ptr2+1
    lda #$04
    sta tmp4
    lda #$01                ; Panel 1 = the Null Signal strikes
    jmp load_manga_custom

cinema_tick_gameover:
    jsr tick_typewriter
    jsr draw_manga_overlays
    lda pad1_new
    and #(BTN_A | BTN_START)
    beq @r
    lda #STATE_TITLE
    sta game_state
    jmp cinema_init_title
@r: rts

cinema_tick_ending:
    jsr tick_typewriter
    jsr draw_manga_overlays
    lda pad1_new
    and #(BTN_A | BTN_START)
    beq @st
    lda boss_select_mode
    bne @ret_bsel_e
    lda #STATE_OVERWORLD
    sta game_state
    jmp call_ow_init
@ret_bsel_e:
    lda #STATE_BOSS_SELECT
    sta game_state
    jmp cinema_init_boss_select
@st:
    rts

; =====================================================================
; STATE 9: DIRECT 9-COLOSSI BOSS SELECT MENU
; =====================================================================
cinema_init_boss_select:
    lda #$00
    sta hud_split_en
    jsr ppu_off
    jsr clear_nametable
    jsr load_cinema_sprites

    ldy #$00
@bp: lda st_pals,y
    sta pal_buf,y
    iny
    cpy #16
    bne @bp
    ldy #$00
@bs: lda cinema_spr_pals,y
    sta pal_buf+16,y
    iny
    cpy #16
    bne @bs

    ; Header (row 2, col 6 -> $2046)
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$46
    sta PPUADDR
    lda #<str_bs_hdr
    sta ptr0
    lda #>str_bs_hdr
    sta ptr0+1
    jsr ppu_write_str

    ; Divider line (row 3 -> $2060)
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$60
    sta PPUADDR
    lda #$02
    ldx #32
@bd: sta PPUDATA
    dex
    bne @bd

    ; Print all 9 Colossi (2-row spacing: rows 5,7,9,11,13,15,17,19,21)
    ldy #$00
@bl:
    lda PPUSTATUS
    lda bs_rhi,y
    sta PPUADDR
    lda bs_rlo,y
    sta PPUADDR
    lda bs_slo,y
    sta ptr0
    lda bs_shi,y
    sta ptr0+1
    tya
    pha
    jsr ppu_write_str
    pla
    tay
    iny
    cpy #$09
    bne @bl

    ; Footer (row 25, col 4 -> $2324)
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$24
    sta PPUADDR
    lda #<str_bs_foot
    sta ptr0
    lda #>str_bs_foot
    sta ptr0+1
    jsr ppu_write_str

    lda #$00
    sta scroll_x
    sta scroll_y
    lda #SONG_OVERTURE
    jsr call_audio_play_song
    jmp ppu_on

str_bs_hdr:  .byte "COLOSSUS BOSS SELECT", 0
str_bs_foot: .byte "A/START:FIGHT   B:TITLE", 0

; Row addresses for rows 5,7,9,11,13,15,17,19,21 at col 4
bs_rhi: .byte $20,$20,$21,$21,$21,$21,$22,$22,$22
bs_rlo: .byte $A4,$E4,$24,$64,$A4,$E4,$24,$64,$A4
bs_cy:  .byte 39, 55, 71, 87, 103, 119, 135, 151, 167

bs_slo: .byte <bs0,<bs1,<bs2,<bs3,<bs4,<bs5,<bs6,<bs7,<bs8
bs_shi: .byte >bs0,>bs1,>bs2,>bs3,>bs4,>bs5,>bs6,>bs7,>bs8
bs0: .byte "01 FERRO-MAW   [PLATFORM]", 0
bs1: .byte "02 HYDRO-LITH  [PIPES]   ", 0
bs2: .byte "03 MONOLITH-K  [PUZ POP] ", 0
bs3: .byte "04 CHITIN-VEIL [SLICER]  ", 0
bs4: .byte "05 VEX-OSIRIS  [PRISM]   ", 0
bs5: .byte "06 SOLARIS     [DANMAKU] ", 0
bs6: .byte "07 LEVIATHAN   [BOARDING]", 0
bs7: .byte "08 KRAAL       [BASTION] ", 0
bs8: .byte "09 ZORATH-IX   [STARDUEL]", 0

cinema_tick_boss_select:
    ; Draw pointer cursor beside selected boss
    lda #18
    sta tmp0
    ldx boss_sel_cursor
    lda bs_cy,x
    sta tmp1
    lda #$23
    sta tmp2
    lda #$02
    sta tmp3
    jsr oam_push

    ; D-Pad Up/Down wraps cleanly across 0..8
    lda pad1_new
    and #(BTN_DOWN | BTN_SELECT)
    beq @cu
    inc boss_sel_cursor
    lda boss_sel_cursor
    cmp #$09
    bcc @mv
    lda #$00
    sta boss_sel_cursor
    jmp @mv
@cu:
    lda pad1_new
    and #BTN_UP
    beq @ca
    dec boss_sel_cursor
    bpl @mv
    lda #$08
    sta boss_sel_cursor
@mv:
    lda #SFX_MOVE
    jsr call_audio_play_sfx

@ca:
    ; A or START -> Launch selected Colossus battle!
    lda pad1_new
    and #(BTN_A | BTN_START)
    beq @cb
    lda #SFX_SELECT
    jsr call_audio_play_sfx
    lda #$01
    sta boss_select_mode
    lda #$06
    sta max_pilot_hp
    lda boss_sel_cursor
    clc
    adc #$01
    sta active_boss_id
    lda #STATE_BOSS_CUTIN
    sta game_state
    jmp cinema_init_boss_cutin

@cb:
    ; B -> Back to Title Screen
    lda pad1_new
    and #BTN_B
    beq @dn
    lda #SFX_BLIP
    jsr call_audio_play_sfx
    lda #$00
    sta boss_select_mode
    lda #STATE_TITLE
    sta game_state
    jmp cinema_init_title
@dn:
    rts
