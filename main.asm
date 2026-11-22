bits 16
org 100h
jmp start
 
; ============================================================
;  CONSTANTS
; ============================================================
PLAYER_W    equ 12          ; sprite width  in pixels
PLAYER_H    equ 16          ; sprite height in pixels
GROUND_TOP  equ 184         ; y where the ground starts (bigger = lower)
LAND_Y      equ GROUND_TOP - PLAYER_H   ; playerY when standing on ground
 
; ============================================================
;  GAME VARIABLES
; ============================================================
playerX     dw 20
playerY     dw 0
gravity     dw 1
yVelocity   dw 0
jmpStrength dw -12
is_Jumping  dw 0
facing      dw 0            ; 0 = looking right, 1 = looking left
 
timeLeft    dw 300          ; HUD countdown
frameCount  dw 0
 
; helper variables for drawing routines
color       db 0
tx          dw 0
ty          dw 0
fontSeg     dw 0
fontOff     dw 0
bufSeg      dw 0            ; segment of the back buffer (see start)
 
start:
    mov ax,cs
    mov ds,ax
    cld
    call initializeGraphics
    call initFont
    call setPalette
 
    ; The back buffer (64000 bytes) is too big to fit inside our .COM
    ; segment together with the code, so we put it in the NEXT 64KB segment.
    mov ax,cs
    add ax,1000h
    mov [bufSeg],ax
    mov es,ax               ; ES = back buffer for the whole game
 
main:
    call readKey
    call applyGravity
    call updateTimer
    call clearBuffer        ; fills with colour 0 = sky blue
    call drawBackground
    call drawHUD
    call drawSprite
    call waitVsync          ; wait for monitor refresh -> smooth, same speed
    call presentFrame
    jmp main
 
; ============================================================
;  GRAPHICS SETUP
; ============================================================
initializeGraphics:
    mov ax,13h              ; 320x200, 256 colours
    int 10h
    ret
 
; ask the BIOS where its built-in 8x8 font lives (for the HUD text)
initFont:
    mov ax,1130h
    mov bh,3
    int 10h                 ; returns ES:BP -> font
    mov [fontSeg],es
    mov [fontOff],bp
    ret
 
; our own colours (VGA DAC uses 0-63 per channel)
setPalette:
    mov dx,3C8h
    xor al,al
    out dx,al               ; start at colour 0
    inc dx                  ; port 3C9h
    mov si,palette
    mov cx,11*3
.l: lodsb
    out dx,al
    loop .l
    ret
 
; ============================================================
;  FRAME HANDLING
; ============================================================
clearBuffer:
    xor di,di
    xor ax,ax
    mov cx,32000
    rep stosw               ; ES = back buffer
    ret
 
waitVsync:
    mov dx,3DAh
.w1:in al,dx
    test al,8
    jnz .w1                 ; wait until retrace is over
.w2:in al,dx
    test al,8
    jz .w2                  ; wait until a new retrace starts
    ret
 
presentFrame:
    push ds
    push es
    mov ax,[bufSeg]         ; read this BEFORE changing DS
    mov ds,ax               ; source      = back buffer
    mov ax,0A000h
    mov es,ax               ; destination = video memory
    xor si,si
    xor di,di
    mov cx,32000
    rep movsw
    pop es
    pop ds
    ret
 
; ============================================================
;  INPUT
; ============================================================
readKey:
    mov ah,01h              ; is a key waiting?
    int 16h
    jz done
    mov ah,00
    int 16h
    cmp ah,01h              ; ESC
    jne notEsc
    jmp quitGame
 
notEsc:
    cmp ah,48h
    je moveUp
    cmp ah,4Bh
    je moveLeft
    cmp ah,4Dh
    je moveRight
    jmp done
 
moveUp:                     ; jump only if standing on the ground
    cmp word [is_Jumping],1
    je done
    cmp word [playerY],LAND_Y
    jne done
    mov ax,[jmpStrength]
    mov [yVelocity],ax
    mov word [is_Jumping],1
    jmp done
 
moveLeft:
    mov word [facing],1
    sub word [playerX],4
    cmp word [playerX],0
    jge done
    mov word [playerX],0
    jmp done
 
moveRight:
    mov word [facing],0
    add word [playerX],4
    cmp word [playerX],320-PLAYER_W
    jle done
    mov word [playerX],320-PLAYER_W
done:
    ret
 
; ============================================================
;  PHYSICS / TIMER
; ============================================================
applyGravity:
    mov bx,[gravity]
    add [yVelocity],bx
    mov bx,[yVelocity]
    add [playerY],bx
 
    cmp word [playerY],LAND_Y
    jl stillInAir
    mov word [is_Jumping],0
    mov word [playerY],LAND_Y
    mov word [yVelocity],0
stillInAir:
    ret
 
updateTimer:                ; ~70 frames per second -> 1 "second"
    inc word [frameCount]
    cmp word [frameCount],70
    jl .d
    mov word [frameCount],0
    cmp word [timeLeft],0
    je .d
    dec word [timeLeft]
.d: ret
 
; ============================================================
;  DRAWING HELPERS
; ============================================================
; fillRect: AX=x  BX=y  CX=width  DX=height  [color]=palette index
fillRect:
    pusha
    mov bp,cx
    mov si,dx
    mov di,ax               ; di = x
    mov ax,bx
    mov dx,320
    mul dx                  ; ax = y*320
    add di,ax               ; di = y*320 + x
    mov al,[color]
.row:
    mov cx,bp
    push di
.px:mov [es:di],al
    inc di
    loop .px
    pop di
    add di,320
    dec si
    jnz .row
    popa
    ret
 
%macro RECT 5               ; x, y, width, height, colour
    mov ax,%1
    mov bx,%2
    mov cx,%3
    mov dx,%4
    mov byte [color],%5
    call fillRect
%endmacro
 
; drawChar: AL = ASCII code, drawn at [tx],[ty] in colour [color]
drawChar:
    pusha
    push ds
    xor ah,ah
    shl ax,3                ; each char = 8 bytes in the font
    add ax,[fontOff]
    mov si,ax
    mov ax,[ty]
    mov dx,320
    mul dx
    add ax,[tx]
    mov di,ax
    mov dl,[color]
    mov ax,[fontSeg]
    mov ds,ax               ; DS now = BIOS font segment
    mov bx,8                ; 8 rows
.row:
    mov ah,[si]
    inc si
    mov cx,8
.bit:
    shl ah,1                ; top bit -> carry
    jnc .skip
    mov [es:di],dl
.skip:
    inc di
    loop .bit
    add di,312              ; next row (320 - 8)
    dec bx
    jnz .row
    pop ds
    popa
    ret
 
; drawText: SI -> zero-terminated string, AX=x, BX=y
drawText:
    pusha
    mov [tx],ax
    mov [ty],bx
.n: lodsb
    test al,al
    jz .e
    call drawChar
    add word [tx],8
    jmp .n
.e: popa
    ret
 
%macro TEXT 3               ; string label, x, y
    mov si,%1
    mov ax,%2
    mov bx,%3
    mov byte [color],6      ; white
    call drawText
%endmacro
 
; numToStr: AX (0-999) -> numStr = "000".."999"
numToStr:
    xor dx,dx
    mov bx,100
    div bx
    add al,'0'
    mov [numStr],al
    mov ax,dx
    xor dx,dx
    mov bx,10
    div bx
    add al,'0'
    mov [numStr+1],al
    add dl,'0'
    mov [numStr+2],dl
    ret
 
; ============================================================
;  THE WORLD
; ============================================================
drawBackground:
    ; ---- clouds (white) ----
    RECT  40, 40, 40, 8, 6
    RECT  48, 32, 24, 8, 6
    RECT 200, 60, 48, 8, 6
    RECT 208, 52, 32, 8, 6
 
    ; ---- hill (green, stepped) ----
    RECT  30,176, 60, 8, 7
    RECT  40,168, 40, 8, 7
    RECT  50,160, 20, 8, 7
 
    ; ---- pipe (scenery for now - no collision yet) ----
    RECT 254,152, 28,32, 7
    RECT 250,144, 36, 8, 7
    RECT 272,152,  6,32,10  ; shading
    RECT 278,144,  8, 8,10
 
    ; ---- question block ----
    RECT 120,120, 16,16, 4  ; border
    RECT 121,121, 14,14, 5  ; yellow face
    RECT 125,124,  6, 2, 4  ; the "?"
    RECT 129,126,  2, 3, 4
    RECT 127,129,  2, 2, 4
    RECT 127,133,  2, 2, 4
 
    ; ---- brick block ----
    RECT 136,120, 16,16, 8
    RECT 136,127, 16, 1, 9
    RECT 143,120,  1, 7, 9
    RECT 139,128,  1, 8, 9
 
    ; ---- ground bricks ----
    RECT   0,GROUND_TOP,320,16, 8
    RECT   0,191,320, 1, 9  ; horizontal mortar
    xor si,si
.g: mov ax,si               ; vertical mortar, top row
    mov bx,GROUND_TOP
    mov cx,1
    mov dx,7
    mov byte [color],9
    call fillRect
    mov ax,si               ; vertical mortar, bottom row (shifted by 8)
    add ax,8
    mov bx,192
    mov cx,1
    mov dx,8
    call fillRect
    add si,16
    cmp si,320
    jl .g
    ret
 
drawHUD:
    TEXT strMario, 16, 8
    TEXT strScore, 16,16
    RECT 104,16, 4, 8, 5    ; little coin icon
    TEXT strCoins,112,16
    TEXT strWorld,176, 8
    TEXT strLevel,184,16
    TEXT strTime, 256, 8
    mov ax,[timeLeft]
    call numToStr
    TEXT numStr,  264,16
    ret
 
; ============================================================
;  THE PLAYER
; ============================================================
drawSprite:
    pusha
    mov si,marioSprite
    xor bx,bx               ; bx = current row
.row:
    mov ax,[playerY]
    add ax,bx
    mov dx,320
    mul dx
    add ax,[playerX]
    mov di,ax               ; di = start of this row on screen
    push si
    mov dx,1                ; step through the sprite row: +1 normally
    cmp word [facing],0
    je .go
    add si,PLAYER_W-1       ; looking left: start at the end, step -1
    mov dx,-1
.go:
    mov cx,PLAYER_W
.col:
    mov al,[si]
    add si,dx
    test al,al              ; colour 0 = transparent
    jz .skip
    mov [es:di],al
.skip:
    inc di
    loop .col
    pop si
    add si,PLAYER_W
    inc bx
    cmp bx,PLAYER_H
    jl .row
    popa
    ret
 
quitGame:
    mov ax,0003h
    int 10h
    mov ax,4C00h
    int 21h
 
; ============================================================
;  DATA
; ============================================================
strMario db 'MARIO',0
strScore db '000000',0
strCoins db 'x00',0
strWorld db 'WORLD',0
strLevel db '1-1',0
strTime  db 'TIME',0
numStr   db '000',0
 
; palette: R,G,B (0-63)
palette:
    db 23,37,63     ; 0  sky blue
    db 50, 9, 0     ; 1  red
    db  5,20,58     ; 2  blue
    db 63,46,28     ; 3  skin
    db 30,15, 2     ; 4  brown
    db 63,50,10     ; 5  yellow
    db 63,63,63     ; 6  white
    db  0,40, 8     ; 7  green
    db 50,24, 6     ; 8  brick orange
    db  0, 0, 0     ; 9  black
    db  0,22, 4     ; 10 dark green
 
; Mario, 12 x 16.  0=transparent 1=red 2=blue 3=skin 4=brown 5=yellow
marioSprite:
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
 