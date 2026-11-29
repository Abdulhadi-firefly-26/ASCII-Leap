initFont:;           bios gives us the address of its 8x8 letters
    mov ax,1130h
    mov bh,3
    int 10h
    mov [fontSeg],es
    mov [fontOff],bp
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


;draws main title screen
showTitle:;          title screen, waits for any key
    call clearBuffer
    mov word [color],12;        neon green border
    mov ax,76
    mov bx,64
    mov cx,168
    mov dx,72
    call fillRect
    mov word [color],0;         inside of the box = sky color
    mov ax,78
    mov bx,66
    mov cx,164
    mov dx,68
    call fillRect
    mov word [color],12
    mov si,strTitle
    mov ax,120;                 (320 - 10 letters * 8) / 2
    mov bx,82
    call drawText
    mov word [color],6
    mov si,strPress
    mov ax,108;                 (320 - 13 letters * 8) / 2
    mov bx,108
    call drawText
    call presentFrame
    mov ah,00h;                 wait for a key
    int 16h
    ret