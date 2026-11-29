; ---------- player and game variables ----------
playerX dw 20
playerY dw 0
playerXSub dw 320    ; fixed-point X (16 subpixels = 1 pixel -> 20 * 16)
playerYSub dw 0      ; fixed-point Y (16 subpixels = 1 pixel)

xVelocity dw 0       ; subpixels/frame
yVelocity dw 0       ; subpixels/frame

; horizontal tuning (16 subpixels = 1 pixel, at 70 FPS)
maxSpeedX dw 44      ; ~2.75 px/frame top speed
accelGround dw 5     ; snappy ground acceleration
accelAir dw 3        ; responsive air control
turnBonus dw 4       ; extra braking when reversing direction
frictionGround dw 5  ; clean stop on ground
frictionAir dw 1     ; light air drag

; vertical tuning (full jump ~71px, clears 64px block height easily)
jmpStrength dw -84   ; ~5.25 px/frame initial jump launch
gravityUp dw 3       ; gravity while rising with jump held
gravityCut dw 8      ; stronger gravity when jump released early (short hop)
gravityFall dw 4     ; slightly heavier falling arc
maxFallSpeed dw 96   ; 6 px/frame terminal velocity (prevents 8px lip tunneling)

groundY dw 184
onGround dw 0        ; 1 when standing on ground, block, or pipe
coyoteTimer dw 0     ; grace frames after walking off a ledge
jumpBuffer dw 0      ; remembers early jump presses before landing
jumpPrev db 0        ; tracks previous frame jump state (prevents auto-pogo)

coinCount dw 0
facing dw 0          ; 0 = looking right, 1 = looking left
timeLeft dw 300
frameCount dw 0

; ---------- keyboard interrupt state ----------
oldInt09Off dw 0
oldInt09Seg dw 0
keyState times 128 db 0

; ---------- helper variables for drawing ----------
color dw 0
rectW dw 0
tx dw 0
ty dw 0
fontSeg dw 0
fontOff dw 0
bufSeg dw 0;         segment where the back buffer lives

; ---------- text ----------
strTitle db 'ASCII-LEAP',0
strPress db 'PRESS ANY KEY',0
strScore db '000000',0
strX db 'x',0
strWorld db 'WORLD',0
strLevel db '1-1',0
strTime db 'TIME',0
numStr db '000',0

; ---------- colors ----------
palette:;            red,green,blue (0 to 63)
    db 3,5,18     ;0 sky (deep forest green)
    db 50,9,0;       1 red
    db 5,20,58;      2 blue
    db 63,46,28;     3 skin
    db 30,15,2;      4 brown
    db 63,50,10;     5 yellow
    db 44,63,48;     6 clouds (pale mint)
    db 8,42,14;      7 pipe green
    db 22,36,12;     8 brick / ground (moss)
    db 0,5,2;        9 mortar lines (almost black)
    db 0,22,6;       10 dark green shading
    db 16,54,22;     11 hill grass
    db 20,63,24;     12 neon green (text)

; ---------- mario picture ----------
marioSprite:;        12 wide 16 tall, 0 = nothing drawn
    db 0,0,0,0,1,1,1,1,1,0,0,0
    db 0,0,0,1,1,1,1,1,1,1,1,1
    db 0,0,0,4,4,4,3,3,4,3,0,0
    db 0,0,4,3,4,3,3,3,4,3,3,3
    db 0,0,4,3,4,4,3,3,3,4,3,3
    db 0,0,0,4,3,3,3,3,4,4,4,0
    db 0,0,0,0,3,3,3,3,3,3,0,0
    db 0,0,0,1,1,2,1,1,1,0,0,0
    db 0,0,1,1,1,2,1,1,2,1,1,1
    db 0,1,1,1,1,2,2,2,2,1,1,1
    db 0,3,3,1,2,5,2,2,5,2,1,3
    db 0,3,3,3,2,2,2,2,2,2,3,3
    db 0,3,3,2,2,2,2,2,2,2,2,3
    db 0,0,0,2,2,2,0,0,2,2,2,0
    db 0,0,4,4,4,0,0,0,0,4,4,4
    db 0,4,4,4,4,0,0,0,0,4,4,4

; ---------- scenery ----------
sceneTable:;         x, y, width, height, color
    dw 40,40,40,8,6;      cloud 1
    dw 48,32,24,8,6
    dw 200,60,48,8,6;     cloud 2
    dw 208,52,32,8,6
    dw 30,176,60,8,11;    hill - bottom step (widest)
    dw 40,168,40,8,11;    hill - middle step
    dw 50,160,20,8,11;    hill - top step (narrowest)
    dw 254,152,28,32,7;   pipe (just a picture for now)
    dw 250,144,36,8,7
    dw 272,152,6,32,10
    dw 278,144,8,8,10
    dw 120,120,16,16,4;   question block
    dw 121,121,14,14,5
    dw 125,124,6,2,4
    dw 129,126,2,3,4
    dw 127,129,2,2,4
    dw 127,133,2,2,4
    dw 136,120,16,16,8;   brick block
    dw 136,127,16,1,9
    dw 143,120,1,7,9
    dw 139,128,1,8,9
    dw 0,184,320,16,8;    ground
    dw 0,191,320,1,9
    dw 0FFFFh;            end of table

; ---------- things mario can touch ----------
solidTable:;         x, y, width, height, type
;                    type: 0 = pipe (solid)   1 = brick (breaks)   2 = question block (gives a coin)
;                          3 = used block (solid)   4 = broken brick (gone)
    dw 254,152,28,32,0;   pipe - main body
    dw 250,144,36,8,0;    pipe - lip on top
    dw 120,120,16,16,2;   question block
    dw 136,120,16,16,1;   brick block
    dw 0FFFFh;            end of table
