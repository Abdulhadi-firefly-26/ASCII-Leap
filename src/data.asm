;********************************************
; Data Segment - Player and Game Variables
;********************************************

; ---------- player and game variables ----------
playerX        dw 20
playerY        dw 0
playerXSub     dw 320     ; fixed-point X (16 subpixels = 1 pixel -> 20 * 16)
playerYSub     dw 0       ; fixed-point Y (16 subpixels = 1 pixel)

xVelocity      dw 0       ; subpixels/frame
yVelocity      dw 0       ; subpixels/frame

; horizontal tuning (16 subpixels = 1 pixel, at 70 FPS)
maxSpeedX      dw 44      ; ~2.75 px/frame top speed
accelGround    dw 5       ; snappy ground acceleration
accelAir       dw 3       ; responsive air control
turnBonus      dw 4       ; extra braking when reversing direction
frictionGround dw 5       ; clean stop on ground
frictionAir    dw 1       ; light air drag

; vertical tuning (full jump ~71px, clears 64px block height easily)
jmpStrength    dw -84     ; ~5.25 px/frame initial jump launch
gravityUp      dw 3       ; gravity while rising with jump held
gravityCut     dw 8       ; stronger gravity when jump released early (short hop)
gravityFall    dw 4       ; slightly heavier falling arc
maxFallSpeed   dw 96      ; 6 px/frame terminal velocity (prevents 8px lip tunneling)

groundY        dw 184

cameraX        dw 0       ; left edge of the screen in world coordinates
levelWidth     dw 960     ; total level width (3 screens wide, max safe ~2000px)


onGround       dw 0       ; 1 when standing on ground, block, or pipe
coyoteTimer    dw 0       ; grace frames after walking off a ledge
jumpBuffer     dw 0       ; remembers early jump presses before landing
jumpPrev       db 0       ; tracks previous frame jump state (prevents auto-pogo)

coinCount      dw 0
score          dw 0       ; player score (0 to 65535)
popCoinX       dw 0       ; world X of coin popping out of a ? block
popCoinY       dw 0       ; world Y of pop-up coin
popCoinTimer   dw 0       ; frames left for pop-up coin animation (0 = inactive)


facing         dw 0       ; 0 = looking right, 1 = looking left
timeLeft       dw 300
frameCount     dw 0

; ---------- keyboard interrupt state ----------
oldInt09Off    dw 0
oldInt09Seg    dw 0
keyState       times 128 db 0

; ---------- helper variables for drawing ----------
color          dw 0
rectW          dw 0
tx             dw 0
ty             dw 0
fontSeg        dw 0
fontOff        dw 0
bufSeg         dw 0      ; segment where the back buffer lives

; ---------- text ----------
strTitle       db 'ASCII-LEAP',0
strPress       db 'PRESS ANY KEY',0
strScore       db '000000',0
strX           db 'x',0
strWorld       db 'WORLD',0
strLevel       db '1-1',0
strTime        db 'TIME',0
numStr         db '000',0

; ---------- colors ----------
palette:                   ; red,green,blue (0 to 63)
    db 3,5,18     ;0 sky (deep forest green)
    db 50,9,0     ;1 red
    db 5,20,58    ;2 blue
    db 63,46,28   ;3 skin
    db 30,15,2    ;4 brown
    db 63,50,10   ;5 yellow
    db 44,63,48   ;6 clouds (pale mint)
    db 8,42,14    ;7 pipe green
    db 22,36,12   ;8 brick / ground (moss)
    db 0,5,2      ;9 mortar lines (almost black)
    db 0,22,6     ;10 dark green shading
    db 16,54,22   ;11 hill grass
    db 20,63,24   ;12 neon green (text)

; ---------- mario picture ----------
marioSprite:               ; 12 wide 16 tall, 0 = nothing drawn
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
sceneTable:                ; x, y, width, height, color
    ; --- Screen 1 (0..319) ---
    dw 40,40,40,8,6       ; cloud 1
    dw 48,32,24,8,6
    dw 200,60,48,8,6      ; cloud 2
    dw 208,52,32,8,6
    dw 30,176,60,8,11     ; hill 1
    dw 40,168,40,8,11
    dw 50,160,20,8,11
    dw 254,152,28,32,7    ; pipe 1
    dw 250,144,36,8,7
    dw 272,152,6,32,10
    dw 278,144,8,8,10
    dw 120,120,16,16,4    ; question block 1
    dw 121,121,14,14,5
    dw 125,124,6,2,4
    dw 129,126,2,3,4
    dw 127,129,2,2,4
    dw 127,133,2,2,4
    dw 136,120,16,16,8    ; brick block 1
    dw 136,127,16,1,9
    dw 143,120,1,7,9
    dw 139,128,1,8,9

    ; --- Screen 2 (320..639) ---
    dw 380,44,40,8,6      ; cloud 3
    dw 388,36,24,8,6
    dw 560,56,48,8,6      ; cloud 4
    dw 568,48,32,8,6
    dw 410,176,60,8,11    ; hill 2
    dw 420,168,40,8,11
    dw 430,160,20,8,11
    dw 360,120,16,16,8    ; brick block 2
    dw 360,127,16,1,9
    dw 367,120,1,7,9
    dw 363,128,1,8,9
    dw 376,120,16,16,4    ; question block 2
    dw 377,121,14,14,5
    dw 381,124,6,2,4
    dw 385,126,2,3,4
    dw 383,129,2,2,4
    dw 383,133,2,2,4
    dw 392,120,16,16,8    ; brick block 3
    dw 392,127,16,1,9
    dw 399,120,1,7,9
    dw 395,128,1,8,9
    dw 524,144,28,40,7    ; tall pipe 2
    dw 520,136,36,8,7
    dw 542,144,6,40,10
    dw 548,136,8,8,10

    ; --- Screen 3 (640..959) ---
    dw 760,40,44,8,6      ; cloud 5
    dw 770,32,24,8,6
    dw 700,176,60,8,11    ; hill 3
    dw 710,168,40,8,11
    dw 720,160,20,8,11
    dw 640,112,16,16,4    ; high question block 3
    dw 641,113,14,14,5
    dw 645,116,6,2,4
    dw 649,118,2,3,4
    dw 647,121,2,2,4
    dw 647,125,2,2,4
    dw 874,152,28,32,7    ; pipe 3
    dw 870,144,36,8,7
    dw 892,152,6,32,10
    dw 898,144,8,8,10

    ; --- Full-level ground (width = 960) ---
    dw 0,184,960,16,8
    dw 0,191,960,1,9
    dw 0FFFFh             ; end of table

; ---------- things mario can touch ----------
solidTable:                ; x, y, width, height, type
    ; Screen 1
    dw 254,152,28,32,0    ; pipe 1 body
    dw 250,144,36,8,0     ; pipe 1 lip
    dw 120,120,16,16,2    ; question block 1
    dw 136,120,16,16,1    ; brick block 1
    ; Screen 2
    dw 360,120,16,16,1    ; brick block 2
    dw 376,120,16,16,2    ; question block 2
    dw 392,120,16,16,1    ; brick block 3
    dw 524,144,28,40,0    ; pipe 2 body
    dw 520,136,36,8,0     ; pipe 2 lip
    ; Screen 3
    dw 640,112,16,16,2    ; question block 3
    dw 874,152,28,32,0    ; pipe 3 body
    dw 870,144,36,8,0     ; pipe 3 lip
    dw 0FFFFh             ; end of table


    ; ---------- floating collectible coins ----------
coinTable:                 ; worldX, worldY, active (1 = visible, 0 = collected)
    ; Screen 1
    dw 70,152,1
    dw 124,96,1
    dw 140,96,1
    dw 264,124,1
    ; Screen 2
    dw 364,96,1
    dw 380,96,1
    dw 396,96,1
    dw 460,148,1
    dw 534,114,1
    ; Screen 3
    dw 644,88,1
    dw 720,148,1
    dw 745,140,1
    dw 770,148,1
    dw 884,124,1
    dw 0FFFFh             ; end of table


; ---------- enemies ----------
enemyTick      db 0

goombaSprite:              ; 12x12 walking Goomba
    db 0,0,0,0,4,4,4,4,0,0,0,0
    db 0,0,0,4,4,4,4,4,4,0,0,0
    db 0,0,4,4,4,4,4,4,4,4,0,0
    db 0,4,4,9,4,4,4,4,9,4,4,0
    db 4,4,4,6,9,4,4,9,6,4,4,4
    db 4,4,4,6,9,4,4,9,6,4,4,4
    db 4,4,4,4,4,4,4,4,4,4,4,4
    db 0,4,4,4,3,3,3,3,4,4,4,0
    db 0,0,0,3,3,3,3,3,3,0,0,0
    db 0,0,0,3,3,3,3,3,3,0,0,0
    db 0,0,9,9,9,0,0,9,9,9,0,0
    db 0,9,9,9,9,0,0,9,9,9,9,0

goombaFlatSprite:          ; 12x6 squished Goomba
    db 0,0,4,4,4,4,4,4,4,4,0,0
    db 0,4,4,9,4,4,4,4,9,4,4,0
    db 4,4,4,6,9,4,4,9,6,4,4,4
    db 4,4,4,4,4,4,4,4,4,4,4,4
    db 0,0,3,3,3,3,3,3,3,3,0,0
    db 0,9,9,9,0,0,0,0,9,9,9,0

enemyTable:                ; worldX, worldY, vx, state(1=alive), timer
    dw 180,172,-1,1,0      ; Screen 1 (patrols before pipe 1)
    dw 330,172,-1,1,0      ; Screen 2 (between pipe 1 and pipe 2)
    dw 460,172, 1,1,0      ; Screen 2 (patrols toward pipe 2)
    dw 620,172,-1,1,0      ; Screen 3 (after pipe 2)
    dw 780,172,-1,1,0      ; Screen 3 (before pipe 3)
    dw 0FFFFh              ; end of table