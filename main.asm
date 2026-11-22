bits 16
org 100h
jmp start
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

color db 0
rectW dw 0
tx dw 0
ty dw 0
fontSeg dw 0
fontOff dw 0
bufSeg dw 0;         segment where the back buffer lives

strMario db 'MARIO',0
strScore db '000000',0
strCoins db 'x00',0
strWorld db 'WORLD',0
strLevel db '1-1',0
strTime db 'TIME',0
numStr db '000',0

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

sceneTable:;         x, y, width, height, color
    dw 40,40,40,8,6;      cloud 1
    dw 48,32,24,8,6
    dw 200,60,48,8,6;     cloud 2
    dw 208,52,32,8,6
    dw 30,176,60,8,7;     hill
    dw 40,168,40,8,7
    dw 50,160,20,8,7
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

start:
    mov ax,cs;no purpose just for explicit initilailzation
    mov ds,ax
    cld
    call initializeGraphics
    call initFont
    call setPalette
    mov ax,cs;           back buffer is too big for this segment so it goes in the next one
    add ax,1000h
    mov [bufSeg],ax
    mov es,ax;           es = back buffer from now on

main:
    call readKey
    call applyGravity
    call updateTimer
    call clearBuffer
    call drawBackground
    call drawHUD
    call drawSprite
    call waitVsync
    call presentFrame
    ;further functions
    jmp main

clearBuffer:
    xor di,di
    xor ax,ax;           color 0 = sky
    mov cx,32000
    rep stosw
    ret

presentFrame:
    push ds
    push es
    mov ax,[bufSeg]
    mov ds,ax;           source = back buffer
    mov ax,0A000h
    mov es,ax;           destination = screen
    xor si,si
    xor di,di
    mov cx,32000
    rep movsw
    pop es
    pop ds
    ret

waitVsync:
    mov dx,3DAh
    wait_end:
    in al,dx
    test al,8
    jnz wait_end
    wait_start:
    in al,dx
    test al,8
    jz wait_start
    ret

initializeGraphics:
    mov ax,13h
    int 10h
    ret

initFont:;           bios gives us the address of its 8x8 letters
    mov ax,1130h
    mov bh,3
    int 10h
    mov [fontSeg],es
    mov [fontOff],bp
    ret

setPalette:
    mov dx,3C8h
    xor al,al
    out dx,al
    inc dx
    mov si,palette
    mov cx,33;           11 colors * 3
    pal_loop:
    lodsb
    out dx,al
    loop pal_loop
    ret

readKey:
    mov ah, 01h;       check if key entered to continue it running
    int 16h
    jz done
    mov ah,00
    int 16h
    cmp ah, 01h
    jne notEsc
    jmp near end

notEsc:
    cmp ah,48h
    je moveUp
    cmp ah,4Bh
    je moveLeft
    cmp ah,4Dh
    je moveRight
    jmp done

    moveUp:;if upKey pressed and on ground
        cmp word [is_Jumping],1
        je done
        mov bx,[groundY]
        sub bx,16;----------------------------adjust accordingly
        cmp [playerY],bx
        jne done
        mov ax,[jmpStrength]
        mov [yVelocity],ax
        mov word [is_Jumping],1
        jmp done

    moveLeft:
        mov word [facing],1
        sub word [playerX], 4
        cmp word [playerX], 0
        jge done
        mov word [playerX], 0
        jmp done

    moveRight:
        mov word [facing],0
        add word [playerX], 4
        cmp word [playerX], 308;     320 - sprite width
        jle done
        mov word [playerX], 308
    done:
        ret

applyGravity:
    mov bx,[gravity]
    add [yVelocity],bx
    mov bx,[yVelocity]
    add [playerY],bx

    mov bx,[groundY];
    sub bx,16;--------------------   adjust accordingly

    cmp [playerY],bx;if playerY<=groundValue------------------------------
    jl stillInAir
    mov word [is_Jumping],0
    mov [playerY],bx
    mov word [yVelocity],0
    stillInAir:
        ret

updateTimer:;        runs about 70 frames per second so 70 frames = 1 second
    inc word [frameCount]
    cmp word [frameCount],70
    jl timerDone
    mov word [frameCount],0
    cmp word [timeLeft],0
    je timerDone
    dec word [timeLeft]
    timerDone:
    ret

fillRect:;           ax=x  bx=y  cx=width  dx=height  [color]
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    mov [rectW],cx
    mov si,dx
    mov di,ax
    mov ax,bx
    mov dx,320;                 offset= x-axis+ y-axis*320
    mul dx
    add di,ax
    mov al,[color]
    fill_row:
    mov cx,[rectW]
    push di
    fill_pixel:
    mov [es:di],al
    inc di
    loop fill_pixel
    pop di
    add di,320
    dec si
    jnz fill_row
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

drawChar:;           al = letter, drawn at tx,ty
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    xor ah,ah
    shl ax,3;                   every letter is 8 bytes
    add ax,[fontOff]
    mov si,ax
    mov ax,[ty]
    mov dx,320
    mul dx
    add ax,[tx]
    mov di,ax
    mov dl,[color]
    mov ax,[fontSeg]
    mov ds,ax;                  ds points to the bios font now
    mov bx,8
    char_row:
    mov ah,[si]
    inc si
    mov cx,8
    char_bit:
    shl ah,1
    jnc char_skip
    mov [es:di],dl
    char_skip:
    inc di
    loop char_bit
    add di,312;                 320-8 goes to next row
    dec bx
    jnz char_row
    pop ds
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

drawText:;           si = string ending with 0, ax=x, bx=y
    push ax
    push si
    mov [tx],ax
    mov [ty],bx
    text_loop:
    lodsb
    cmp al,0
    je text_done
    call drawChar
    add word [tx],8
    jmp text_loop
    text_done:
    pop si
    pop ax
    ret

numToStr:;           ax (0 to 999) becomes 3 letters in numStr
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

drawBackground:
    mov si,sceneTable
    scene_loop:
    cmp word [si],0FFFFh
    je scene_done
    mov ax,[si]
    mov bx,[si+2]
    mov cx,[si+4]
    mov dx,[si+6]
    mov di,[si+8]
    mov [color],di;      only low byte is used
    call fillRect
    add si,10
    jmp scene_loop
    scene_done:

    xor si,si;           black lines between the ground bricks
    mortar_loop:
    mov byte [color],9
    mov ax,si
    mov bx,[groundY]
    mov cx,1
    mov dx,7
    call fillRect
    mov ax,si
    add ax,8;                   second row is shifted
    mov bx,192
    mov cx,1
    mov dx,8
    call fillRect
    add si,16
    cmp si,320
    jl mortar_loop
    ret

drawHUD:
    mov byte [color],6;         white text
    mov si,strMario
    mov ax,16
    mov bx,8
    call drawText
    mov si,strScore
    mov ax,16
    mov bx,16
    call drawText
    mov si,strCoins
    mov ax,112
    mov bx,16
    call drawText
    mov si,strWorld
    mov ax,176
    mov bx,8
    call drawText
    mov si,strLevel
    mov ax,184
    mov bx,16
    call drawText
    mov si,strTime
    mov ax,256
    mov bx,8
    call drawText
    mov ax,[timeLeft]
    call numToStr
    mov si,numStr
    mov ax,264
    mov bx,16
    call drawText

    mov byte [color],5;         small coin next to the x00
    mov ax,104
    mov bx,16
    mov cx,4
    mov dx,8
    call fillRect
    ret

drawSprite:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    mov si,marioSprite
    mov bx,0;                   row number
    sprite_row:
    mov ax,[playerY]
    add ax,bx
    mov dx,320;                 offset= x-axis+ y-axis*320
    mul dx
    add ax,[playerX]
    mov di,ax
    push si
    mov dx,1;                   read the row forward
    cmp word [facing],0
    je sprite_go
    add si,11;                  looking left so read the row backwards
    mov dx,-1
    sprite_go:
    mov cx,12;                  sprite width
    sprite_col:
    mov al,[si]
    add si,dx
    cmp al,0
    je sprite_skip
    mov [es:di],al
    sprite_skip:
    inc di
    loop sprite_col
    pop si
    add si,12
    inc bx
    cmp bx,16;                  sprite height
    jl sprite_row
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

end:
    mov ax,0003h
    int 10h
    mov ax,4C00h
    int 21h