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