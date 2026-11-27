; ---------- screen setup ----------
initializeGraphics:
    mov ax,13h
    int 10h
    ret

setPalette:
    mov dx,3C8h
    xor al,al
    out dx,al
    inc dx
    mov si,palette
    mov cx,39;           13 colors * 3
    pal_loop:
    lodsb
    out dx,al
    loop pal_loop
    ret

; ---------- every frame ----------
clearBuffer:
    xor di,di
    xor ax,ax;           color 0 = sky
    mov cx,32000
    rep stosw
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

; ---------- basic shape ----------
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
