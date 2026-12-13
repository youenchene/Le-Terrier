; F4 banks 5..7. The console switches and joystick cannot skip the finale.
BossStart
    lda #3
    sta state
    lda #1
    sta held
    lda #0
    sta CTRLPF
    sta AUDV1
    sta beat
    sta note
    sta rage
    lda #4
    sta AUDC0
    lda #12
    sta AUDC1
    lda #Gold
    sta COLUP0
    sta COLUP1
    ldx #0
    lda #58
    jsr Place
    inx
    lda #66
    jsr Place
    sta WSYNC
    sta HMOVE
    jmp Threat
Place
    sec
    sta WSYNC
Coarse
    sbc #15
    bcs Coarse
    eor #7
    asl
    asl
    asl
    asl
    sta HMP0,x
    sta RESP0,x
    rts
BossSync
    lda #2
    sta VSYNC
    sta WSYNC
    sta WSYNC
    sta WSYNC
    lda #0
    sta VSYNC
    lda #BlankTicks
    sta TIM64T
    lda beat
    bne Threat
    inc rage
    lda rage
    cmp #150                ; 15 seconds, then keep the song clock running
    bcc Threat
    lda #1
    sta state
    lda #4
    sta AUDC0
    lda #12
    sta AUDC1
    jmp LeaveBoss
Threat
    jsr IntroMusic
    ldy rage
    lda Poses,y
    tay
    lda Starts,y
    tax
    clc
    adc #30
    sta stopRow
    lda #3
    sta NUSIZ0
    sta NUSIZ1
    sta VDELP0
    sta VDELP1
WaitBossTimer
    lda INTIM
    bne WaitBossTimer
    sta WSYNC
    sta VBLANK
NextBossRow
    ldy #5
BossLine
    sta WSYNC
    lda Face6,x
    sta COLUPF
    lda Face0,x
    sta PF0
    lda Face1,x
    sta PF1
    lda Face2,x
    sta PF2
    nop
    lda Face3,x
    sta PF0
    lda Face4,x
    sta PF1
    lda Face5,x
    sta PF2
    dey
    bne BossLine
    inx
    cpx stopRow
    bne NextBossRow
    sta WSYNC
    lda #0
    sta PF0
    sta PF1
    sta PF2
    ldx #1
QuoteLine
    stx lineIdx
    sta WSYNC
    lda Quote0,x
    sta GRP0
    lda Quote1,x
    sta GRP1
    lda Quote2,x
    sta GRP0
    ldy Quote5,x
    lda Quote4,x
    sta temp
    lda Quote3,x
    ldx temp
    nop
    sta GRP1
    stx GRP0
    sty GRP1
    sta GRP0
    ldx lineIdx
    inx
    cpx #42
    bne QuoteLine
    sta WSYNC
    lda #2
    sta VBLANK
    lda #0
    sta PF0
    sta PF1
    sta PF2
    sta GRP0
    sta GRP1
    sta GRP0
    sta NUSIZ0
    sta NUSIZ1
    sta VDELP0
    sta VDELP1
    ldx #Overscan
BossTail
    sta WSYNC
    dex
    bne BossTail
    jmp BossSync
Starts
    byte 0,30,60,90,120,150,180,210
    ORG $f200
    include "art.inc"
    include "intro.asm"
