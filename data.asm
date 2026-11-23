; ---------- player and game variables ----------
playerX dw 20
playerY dw 0
gravity dw 1
yVelocity dw 0
groundY dw 184;      the ground position--------adjust according to height increase means down. decreasing it means up
jmpStrength dw -12
is_Jumping dw 0
facing dw 0;         0 = looking right, 1 = looking left
timeLeft dw 300
frameCount dw 0

; ---------- helper variables for drawing ----------
color dw 0
rectW dw 0
tx dw 0
ty dw 0
fontSeg dw 0
fontOff dw 0
bufSeg dw 0;         segment where the back buffer lives

; ---------- text ----------
strMario db 'MARIO',0
strScore db '000000',0
strCoins db 'x00',0
strWorld db 'WORLD',0
strLevel db '1-1',0
strTime db 'TIME',0
numStr db '000',0

; ---------- colors ----------
palette:;            red,green,blue (0 to 63)
    db 23,37,63;     0 sky
    db 50,9,0;       1 red
    db 5,20,58;      2 blue
    db 63,46,28;     3 skin
    db 30,15,2;      4 brown
    db 63,50,10;     5 yellow
    db 63,63,63;     6 white
    db 0,40,8;       7 green
    db 50,24,6;      8 brick
    db 0,0,0;        9 black
    db 0,22,4;       10 dark green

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
    dw 40,40,40,8,6;    cloud 1 - wide bottom part
    dw 48,32,24,8,6;     cloud 1 - small bump on top
    dw 200,60,48,8,6;    cloud 2 - wide bottom part
    dw 208,52,32,8,6;     cloud 2 - small bump on top
    dw 30,176,60,8,7;     hill - bottom step (widest)
    dw 40,168,40,8,7;     hill - middle step
    dw 50,160,20,8,7;     hill - top step (narrowest)
    dw 254,152,28,32,7;   pipe - main body
    dw 250,144,36,8,7;    pipe - wider lip on top
    dw 272,152,6,32,10;   pipe - dark shading strip on the body
    dw 278,144,8,8,10;    pipe - dark shading on the lip
    dw 120,120,16,16,4;   question block - brown square (the border)
    dw 121,121,14,14,5;   question block - yellow face
    dw 125,124,6,2,4;   question block - "?" top curve
    dw 129,126,2,3,4;   question block - "?" right side
    dw 127,129,2,2,4;   question block - "?" middle stem
    dw 127,133,2,2,4;   question block - "?" dot
    dw 136,120,16,16,8;   brick block - orange square
    dw 136,127,16,1,9;   brick block - horizontal black line across the middle
    dw 143,120,1,7,9;   brick block - vertical line in the top half
    dw 139,128,1,8,9;   brick block - vertical line in the bottom half
    dw 0,184,320,16,8;    ground - orange strip across the whole screen
    dw 0,191,320,1,9;   ground - horizontal black line between the two brick rows
    dw 0FFFFh;   end of table
