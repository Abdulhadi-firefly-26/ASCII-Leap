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
    mov [color],di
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
