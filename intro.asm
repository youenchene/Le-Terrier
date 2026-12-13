; Refrain F. Each byte packs volume (3 bits) and AUDF0 (5 bits).
IntroMusic
    ldx note
    lda #12
    sta AUDC0
    ldy beat
    lda Vocal0,x
    cpy #1
    bcc VocalOut
    lda Vocal1,x
    cpy #2
    bcc VocalOut
    lda Vocal2,x
    cpy #FPS/10-2
    bcc VocalOut
    lda Vocal3,x
    cpy #FPS/10-1
    bcc VocalOut
    lda Vocal4,x
VocalOut
    sta AUDF0
    lsr
    lsr
    lsr
    lsr
    lsr
    sta AUDV0
    lda #0
    sta AUDV1
    inc beat
    lda beat
    cmp #FPS/10
    bcc Played
    lda #0
    sta beat
    inc note
    lda note
    cmp #140
    bcc Played
    lda #0
    sta note
Played
    rts
    include "refrain.inc"
