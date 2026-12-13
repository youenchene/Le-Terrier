    processor 6502
VSYNC   = $00
VBLANK  = $01
WSYNC   = $02
NUSIZ0  = $04
NUSIZ1  = $05
COLUP0  = $06
COLUP1  = $07
COLUPF  = $08
CTRLPF  = $0a
PF0     = $0d
PF1     = $0e
PF2     = $0f
RESP0   = $10
AUDC0   = $15
AUDC1   = $16
AUDF0   = $17
AUDF1   = $18
AUDV0   = $19
AUDV1   = $1a
GRP0    = $1b
GRP1    = $1c
HMP0    = $20
VDELP0  = $25
VDELP1  = $26
HMOVE   = $2a
INPT4   = $0c
SWCHA   = $280
SWCHB   = $282
INTIM   = $284
TIM64T  = $296

    IFCONST NTSC
FPS = 60
BlankTicks = 48
Overscan = 25
Blue = $86
Grass = $c6
Gold = $1c
    ELSE
FPS = 50
BlankTicks = 86
Overscan = 43
    IFCONST SECAM
Blue = $02
Grass = $08
Gold = $0c
    ELSE
Blue = $d6
Grass = $56
Gold = $2c
    ENDIF
    ENDIF

    SEG.U Ram
    ORG $80
px      ds 1
py      ds 1
rx      ds 1
ry      ds 1
state   ds 1                ; 0 title, 1 playing, 2 results, 3 JBAM
tick    ds 1
LevelSeconds = 40
HuntSeconds = 4*LevelSeconds
elapsed ds 1                ; whole seconds since start
fraction ds 1
award   ds 1
age     ds 1
score   ds 5                ; most significant digit first
best    ds 5
held    ds 1
seed    ds 1
ding    ds 1
ink     ds 1
wall0   ds 2
wall1   ds 2
wall2   ds 2
hero    ds 2
bunny   ds 2
nextB   ds 1
digits  ds 10
hud     ds 30
stretch ds 1
stopRow ds 1
temp    ds 1
lineIdx ds 1
oneScore ds 1
beat    ds 1
note    ds 1
rage    ds 1
last    ds 1               ; index of last active rabbit
xs      ds 4
ys      ds 4
delays  ds 4
cuts    ds 4
ptrLo   ds 4
ptrHi   ds 4
band    ds 1
limit   ds 1
slot    ds 1

    SEG Code
    ORG $f000
    IF BANK < 5
Start
    sei
    cld
    lda #0
    tax
Clear
    dex
    txs
    pha
    bne Clear
    ldx #$ff
    txs
    lda #$a7
    sta seed
    lda #4
    sta AUDC0
    lda #12
    sta AUDC1

Sync
    lda #2
    sta VSYNC
    sta WSYNC
    sta WSYNC
    sta WSYNC
    lda #0
    sta VSYNC
    lda #BlankTicks
    sta TIM64T
    inc tick
    lda SWCHB
    lsr
    bcc ResetKey
    bit INPT4
    bpl FireKey
    lda #0
    sta held
    beq Continue
FireKey
    lda state
    cmp #1
    beq Latch
ResetKey
    lda held
    bne Continue
    jsr NewRound
    jmp LatchStart
Latch
    lda #1
    sta held
Continue
    lda state
    cmp #1
    bne Prepare
    inc fraction
    lda fraction
    cmp #FPS
    bne AgeRabbit
    lda #0
    sta fraction
    inc elapsed
    lda elapsed
    cmp #HuntSeconds
    bne AgeRabbit
    jmp EnterBoss
AgeRabbit
    inc age
    lda age
    cmp #FPS/2
    bne Update
    lda #0
    sta age
    lda award
    cmp #1
    beq Update
    dec award
    jmp Update
LatchStart
    lda #1
    sta held
Update
    jsr Move
    jsr Service
    jsr Scene
    lda ding
    beq Volume
    dec ding
    sta AUDF0
    lsr
Volume
    sta AUDV0
Prepare
    lda #0
    sta CTRLPF
    lda state
    cmp #1
    beq GameColors
    lda state
    beq TitleSound
    jsr Service
    jmp MenuSprites
TitleSound
    jsr Music
MenuSprites
    ldx #0
    lda #58
    jsr Position
    inx
    lda #66
    jsr Position
    lda #Grass
    sta COLUP0
    sta COLUP1
    jmp MenuReady
GameColors
    lda #$0e
    sta COLUP0
    lda #Blue
    sta COLUP1
MenuReady
    jsr Numbers
Wait
    lda INTIM
    bne Wait
    sta WSYNC
    sta HMOVE
    lda state
    cmp #1
    beq DrawPlay
    bcc DrawTitle
    jmp Results
DrawTitle
    jmp Title
DrawPlay
    lda #Gold
    sta COLUPF
    lda #3
    sta stretch
    ldx #0
    ldy #3
    lda #0
    sta VBLANK
    jsr PrintHUD            ; 15 lines
    sta WSYNC
    jsr ClearPF             ; one spacer
    lda #1
    sta CTRLPF
    ldy #0
    lda (hero),y
    tax
    lda (bunny),y
    sta nextB
    lda Gradient,y
Row
    sta WSYNC
    sta COLUPF
    stx GRP0
    lda nextB
    sta GRP1
    lda (wall0),y
    sta PF0
    lda (wall1),y
    sta PF1
    lda (wall2),y
    sta PF2
    iny
    cpy limit
    beq Reposition
SecondLine
    sta WSYNC
    lda (hero),y
    tax
    lda (bunny),y
    sta nextB
    lda Gradient,y
    cpy #88
    bne Row
    jmp EndFrame

; Reuse P1 at the start of each new vertical band. The last line of the
; preceding band has no rabbit pixels. Hold the playfield, strobe RESP1
; at the new X, then load the next bitmap pointer on the following line.
Reposition
    lda (hero),y
    sta temp
    ldx band
    lda delays+1,x
    tax
    lda temp
    sta WSYNC
CoarseX
    dex
    bne CoarseX
    sta RESP0+1
    sta WSYNC
    sta GRP0
    lda Gradient,y
    sta COLUPF
    lda (wall0),y
    sta PF0
    lda (wall1),y
    sta PF1
    lda (wall2),y
    sta PF2
    inc band
    ldx band
    lda ptrLo,x
    sta bunny
    lda ptrHi,x
    sta bunny+1
    lda cuts,x
    sta limit
    iny
    jmp SecondLine

Title
    ldx #0
    lda #26
    sta stopRow
    lda #0
    sta VBLANK
    jmp Banner
Results
    ldx #26
    lda #45
    ldy oneScore
    beq BothScores
    ldx #45
    lda #64
BothScores
    sta stopRow
    lda #0
    sta VBLANK
    jmp Banner
; 114 lines of lettering, 2 blank, 30 digits, 10 blank, 36 prompt
ResultNumbers
    jsr ClearPF
    lda #Gold
    sta COLUPF
    lda #6
    sta stretch
    ldy #6
    ldx #0
    sta WSYNC
    jsr PrintHUD
    sta WSYNC
    jsr ClearPF
    ldx #9
Pause
    sta WSYNC
    dex
    bne Pause
    ldx #36
    lda #72
    sta stopRow
    jmp Prompt
Banner
    ldy #6
ArtLine
    sta WSYNC
    lda Art6,x
    sta COLUPF
    lda Art0,x
    sta PF0
    lda Art1,x
    sta PF1
    lda Art2,x
    sta PF2
    nop
    lda Art3,x
    sta PF0
    lda Art4,x
    sta PF1
    lda Art5,x
    sta PF2
    dey
    bne ArtLine
    inx
    cpx stopRow
    bne Banner
    sta WSYNC
    cpx #26
    bne ResultNumbers
    ldx #1                   ; initial blank scanline already spent on setup
    lda #36
    sta stopRow
Prompt
    ; Three close copies per player, interleaved eight pixels apart.
    lda #3
    sta NUSIZ0
    sta NUSIZ1
    sta VDELP0
    sta VDELP1
SmallLine
    stx lineIdx
    sta WSYNC
    lda Small0,x
    sta GRP0
    lda Small1,x
    sta GRP1
    lda Small2,x
    sta GRP0
    ldy Small5,x
    lda Small4,x
    sta temp
    lda Small3,x
    ldx temp
    nop
    sta GRP1                 ; cycles 44, 47, 50, 53: latch remaining copies
    stx GRP0
    sty GRP1
    sta GRP0
    ldx lineIdx
    inx
    cpx stopRow
    bne SmallLine
EndFrame
    sta WSYNC
Blank
    lda #2
    sta VBLANK
    jsr ClearPF
    sta GRP0
    sta GRP1
    sta GRP0
    sta NUSIZ0
    sta NUSIZ1
    sta VDELP0
    sta VDELP1
    ldx #Overscan
Tail
    sta WSYNC
    dex
    bne Tail
    jmp Sync
ClearPF
    lda #0
    sta PF0
    sta PF1
    sta PF2
    rts

; 40 independent playfield bits. Rewrite PF0/1/2 for the right half.
PrintHUD
    sta WSYNC
    lda hud,x
    sta PF0
    lda hud+5,x
    sta PF1
    lda hud+10,x
    sta PF2
    REPEAT 5
    nop
    REPEND
    lda hud+15,x
    sta PF0
    lda hud+20,x
    sta PF1
    lda hud+25,x
    sta PF2
    dey
    bne PrintHUD
    inx
    cpx #5
    beq Printed
    ldy stretch
    jmp PrintHUD
Printed
    rts

NewRound
    lda #0
    ldx #4
ZeroScore
    sta score,x
    dex
    bpl ZeroScore
    sta elapsed
    sta fraction
    sta age
    sta ding
    sta tick
    sta AUDV1
    sta oneScore
    sta last
    lda #255
    sta cuts
    lda #1
    sta state
    lda #9
    sta award
    lda #76
    sta px
    lda #41
    sta py
    lda #118
    sta xs
    lda #22
    sta ys
    rts
Finish
    inc state
    ldx #0
Compare
    lda score,x
    cmp best,x
    bcc Keep
    bne Record
    inx
    cpx #5
    bne Compare
    beq Single
Record
    lda score,x
    sta best,x
    inx
    cpx #5
    bne Record
Single
    inc oneScore
Keep
    rts

Numbers
    ldx #4
CopyDigits
    lda score,x
    sta digits,x
    lda best,x
    sta digits+5,x
    dex
    bpl CopyDigits
    lda state
    cmp #1
    bne Convert
    lda #11
    sta digits+5
    lda #10
    sta digits+7
    lda #HuntSeconds
    sec
    sbc elapsed
    ldx #0
Minutes
    cmp #60
    bcc Seconds
    sbc #60
    inx
    jmp Minutes
Seconds
    stx digits+6
    ldx #0
Tens
    cmp #10
    bcc Units
    sbc #10
    inx
    jmp Tens
Units
    stx digits+8
    sta digits+9
Convert
    ; Hide leading zeroes, always retaining the units digit.
    ldx #0
    jsr Trim
    lda state
    cmp #2
    bne AllDigits
    lda oneScore
    beq ShowBoth
    ; Trim left X on the first significant digit. Centre that suffix
    ; within all ten cells rather than printing two identical numbers.
    txa
    clc
    adc #5
    lsr
    pha
    ldy #9
    lda #11
ClearDigits
    sta digits,y
    dey
    bpl ClearDigits
    pla
    tay
Centre
    lda score,x
    sta digits,y
    iny
    inx
    cpx #5
    bne Centre
    beq AllDigits
ShowBoth
    ldx #5
    jsr Trim
AllDigits
    ldx #9
Offsets
    lda digits,x
    asl
    asl
    clc
    adc digits,x
    sta digits,x
    dex
    bpl Offsets
    ldx #0
BuildRow
    MAC HALF
    ldy digits+{1}
    lda Reverse,y
    asl
    asl
    asl
    asl
    sta hud+{2},x
    ldy digits+{1}+1
    lda Normal,y
    asl
    asl
    asl
    asl
    ldy digits+{1}+2
    ora Normal,y
    sta hud+{2}+5,x
    ldy digits+{1}+4
    lda Reverse,y
    asl
    asl
    asl
    asl
    ldy digits+{1}+3
    ora Reverse,y
    sta hud+{2}+10,x
    ENDM
    HALF 0,0
    HALF 5,15
    inc digits
    inc digits+1
    inc digits+2
    inc digits+3
    inc digits+4
    inc digits+5
    inc digits+6
    inc digits+7
    inc digits+8
    inc digits+9
    inx
    cpx #5
    bne BuildRow
    rts
Trim
    ldy #4
NextZero
    lda digits,x
    bne NonZero
    lda #11
    sta digits,x
    inx
    dey
    bne NextZero
NonZero
    rts

Scene
    lda elapsed
    cmp #2
    bcs Tunnel
    ldx #0
    lda fraction
    cmp #FPS/2
    bcc Early
    inx
Early
    lda elapsed
    beq Entrance
    inx
    inx
Entrance
    txa
    tay
    ldx #4
    bne Switch
Tunnel
    ldx #0
Level
    cmp #LevelSeconds
    bcc Selected
    sbc #LevelSeconds
    inx
    jmp Level
Selected
    lda tick
    lsr
    lsr
    lsr
    lsr
    and #3
    tay
Switch
    lda $fff4,x             ; F4 banks 0..3: tunnels, 4: entrance
    lda P0Lo,y
    sta wall0
    lda P0Hi,y
    sta wall0+1
    lda P1Lo,y
    sta wall1
    lda P1Hi,y
    sta wall1+1
    lda P2Lo,y
    sta wall2
    lda P2Hi,y
    sta wall2+1
    sec
    lda #<Player
    sbc py
    sta hero
    lda #>Player
    sbc #0
    sta hero+1
    ldx last
RabbitPointers
    sec
    lda #<Rabbit
    sbc ys,x
    sta ptrLo,x
    lda #>Rabbit
    sbc #0
    sta ptrHi,x
    dex
    bpl RabbitPointers
    lda ptrLo
    sta bunny
    lda ptrHi
    sta bunny+1
    ldx #0
    stx band
    lda cuts
    sta limit
    lda px
    jsr Position
    inx
    lda xs
Position
    sec
    sta WSYNC
Divide
    sbc #15
    bcs Divide
    eor #7
    asl
    asl
    asl
    asl
    sta HMP0,x
    sta RESP0,x
    rts

Move
    lda SWCHA
    tax
    bmi NoRight
    lda px
    cmp #148
    bcs NoRight
    inc px
    inc px
NoRight
    txa
    and #$40
    bne NoLeft
    lda px
    cmp #5
    bcc NoLeft
    dec px
    dec px
NoLeft
    txa
    and #$10
    bne NoUp
    lda py
    cmp #4
    bcc NoUp
    dec py
NoUp
    txa
    and #$20
    bne Still
    lda py
    cmp #76
    bcs Still
    inc py
Still
    rts
    ELSE
    include "boss.asm"
Dispatch
    lda state
    cmp #1
    beq Rabbits
    jsr IntroMusic
    jmp ReturnService
Rabbits
    lda #4
    sta AUDC0
    lda elapsed
    ldx #0
Count
    cmp #LevelSeconds
    bcc Counted
    sbc #LevelSeconds
    inx
    bne Count
Counted
    cpx last
    beq Catch
    stx last
    txa
    asl
    asl
    sta slot
    ldx last
NewBand
    txa
    clc
    adc slot
    tay
    lda Boundaries,y
    sta cuts,x
    lda InitialX,x
    sta xs,x
    lda InitialDelay,x
    sta delays,x
    lda BaseY,y
    clc
    adc #4
    sta ys,x
    dex
    bpl NewBand
    jmp ReturnService
Catch
    ldx last
CheckRabbit
    lda px
    sec
    sbc xs,x
    clc
    adc #7
    cmp #15
    bcs Miss
    lda py
    sec
    sbc ys,x
    clc
    adc #7
    cmp #15
    bcs Miss
    stx slot
    ldx #4
    lda award
AddDigit
    clc
    adc score,x
    cmp #10
    bcc SaveDigit
    sbc #10
    sta score,x
    dex
    lda #1
    jmp AddDigit
SaveDigit
    sta score,x
    lda #0
    sta age
    lda #9
    sta award
    lda #14
    sta ding
    ldx slot
Spawn
    jsr Random
    cpx #0
    bne CoarseSpawn
    and #127
    clc
    adc #10
    bne SaveX
CoarseSpawn
    and #7
    tay
    lda DelayTable,y
    sta delays,x
    lda XTable,y
SaveX
    sta xs,x
    sec
    sbc px
    clc
    adc #22
    cmp #45
    bcc Spawn
    jsr Random
    ldy last
    and YMask,y
    sta temp
    tya
    asl
    asl
    clc
    adc slot
    tay
    lda BaseY,y
    clc
    adc temp
    sta ys,x
    jmp ReturnService
Miss
    dex
    bmi NoCatch
    jmp CheckRabbit
NoCatch
    jmp ReturnService
Boundaries
    byte 255,0,0,0, 44,255,0,0, 29,58,255,0, 22,44,66,255
BaseY
    byte 8,0,0,0, 4,48,0,0, 3,32,61,0, 3,25,47,69
YMask
    byte 63,15,7,7
InitialX
    byte 118,36,96,51
InitialDelay
    byte 0,6,10,7
DelayTable
    byte 5,6,7,8,9,10,11,12
XTable
    ; RESP1 draws at 15*delay-57; Position draws at logical X minus 3.
    byte 21,36,51,66,81,96,111,126
Random
    lda seed
    asl
    bcc Save
    eor #$1d
Save
    sta seed
    clc
    rts
    ENDIF
    IF BANK < 5
P0Lo
    byte <F0P0,<F1P0,<F2P0,<F3P0
P0Hi
    byte >F0P0,>F1P0,>F2P0,>F3P0
P1Lo
    byte <F0P1,<F1P1,<F2P1,<F3P1
P1Hi
    byte >F0P1,>F1P1,>F2P1,>F3P1
P2Lo
    byte <F0P2,<F1P2,<F2P2,<F3P2
P2Hi
    byte >F0P2,>F1P2,>F2P2,>F3P2
    ; Padding covers sprite offsets up to 76 and reads up to row 88.
    ds 80,0
Player
    byte $18,$18,$00,$42,$c3,$c3,$42,$00,$18,$18
    ds 80,0
Rabbit
    byte $42,$66,$66,$24,$7e,$db,$ff,$7e,$3c,$7e,$66
    ds 80,0
; A sixteenth every 100 ms. The high voice skips off the beat while the
; low voice alternates roots and fifths. Only menus call this routine.
Music
    ldx note
    lda Melody,x
    sta AUDF0
    beq Quiet
    lda #5
    ldy beat
    beq Quiet
    lda #3
    cpy #FPS/10-1
    bcc Quiet
    lda #0
Quiet
    sta AUDV0
    txa
    lsr
    tax
    lda Bass,x
    sta AUDF1
    lda note
    and #1
    eor #1
    asl
    asl
    sta AUDV1
    inc beat
    lda beat
    cmp #FPS/10
    bcc MusicDone
    lda #0
    sta beat
    inc note
    lda note
    and #63
    sta note
MusicDone
    rts
Bass
    ; AUDC1=12: C4/G3, F3/C4 and G3/D4.
    byte 19,26,19,26,23,15,26,17
    byte 29,19,29,19,26,17,19,26
    byte 19,26,19,26,29,19,29,19
    byte 26,17,26,17,19,26,19,26
    include "art.inc"
Melody
    ; C major: a hopping call, a pause, then a descending chuckle.
    byte 29,0,23,19,0,23,19,0,17,19,23,0,26,0,0,0
    byte 22,0,17,14,0,17,22,0,19,23,26,0,29,0,0,0
    byte 14,0,14,11,0,14,19,0,17,0,17,14,0,17,22,0
    byte 19,15,12,0,19,23,26,0,23,19,14,0,29,0,0,0
    ENDIF
    ; Fixed-address F4 gateways, identical in every bank.
    ORG $ffb0
Service
    lda $fff9
    IF BANK >= 5
    jmp Dispatch
    ELSE
    ds 3,0
    ENDIF
ReturnService
    lda $fff4
    rts
    ORG $ffd0
EnterBoss
    lda $fff9
    IF BANK >= 5
    jmp BossStart
    ELSE
    ds 3,0
    ENDIF
LeaveBoss
    lda $fff4
    IF BANK < 5
    jsr Finish
    jmp Prepare
    ELSE
    ds 6,0
    ENDIF
Boot
    lda $fff4
    IF BANK < 5
    jmp Start
    ENDIF
    ORG $fffc
    word Boot,Boot
