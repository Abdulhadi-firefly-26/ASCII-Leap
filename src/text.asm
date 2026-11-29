;********************************************
; Text Module - Font Initialization, Character and String Drawing, Number Formatting
;********************************************

;********************************************
; Initializes font by getting BIOS 8x8 font address
;********************************************
initFont:
    mov ax, 1130h
    mov bh, 3
    int 10h
    mov [fontSeg], es
    mov [fontOff], bp
    ret

;********************************************
; Draws a single character at tx,ty with current color
; drawChar(al = character)
;********************************************
drawChar:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    xor ah, ah
    shl ax, 3                       ; every letter is 8 bytes
    add ax, [fontOff]
    mov si, ax
    mov ax, [ty]
    mov dx, 320
    mul dx
    add ax, [tx]
    mov di, ax
    mov dl, [color]
    mov ax, [fontSeg]
    mov ds, ax                      ; ds points to the bios font now
    mov bx, 8
char_row:
    mov ah, [si]
    inc si
    mov cx, 8
char_bit:
    shl ah, 1
    jnc char_skip
    mov [es:di], dl
char_skip:
    inc di
    loop char_bit
    add di, 312                     ; 320-8 goes to next row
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

;********************************************
; Draws a null-terminated string at ax,bx
; drawText(si = string, ax = x, bx = y)
;********************************************
drawText:
    push ax
    push si
    mov [tx], ax
    mov [ty], bx
text_loop:
    lodsb
    cmp al, 0
    je text_done
    call drawChar
    add word [tx], 8
    jmp text_loop
text_done:
    pop si
    pop ax
    ret

;********************************************
; Converts AX (0-999) to 3-digit string in numStr
; numToStr(ax = number)
;********************************************
numToStr:
    xor dx, dx
    mov bx, 100
    div bx
    add al, '0'
    mov [numStr], al
    mov ax, dx
    xor dx, dx
    mov bx, 10
    div bx
    add al, '0'
    mov [numStr+1], al
    add dl, '0'
    mov [numStr+2], dl
    ret

;********************************************
; Formats [score] into 6-digit strScore ('000000')
;********************************************
scoreToStr:
    push ax
    push bx
    push cx
    push dx
    push di

    mov byte [strScore], '0'        ; leading digit (max 16-bit score is 065535)
    mov ax, [score]
    mov bx, 10
    mov di, strScore + 5            ; fill right-to-left from last digit
    mov cx, 5
score_loop:
    xor dx, dx
    div bx                          ; ax = quotient, dx = remainder (0..9)
    add dl, '0'
    mov [di], dl
    dec di
    loop score_loop

    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

;********************************************
; Draws main title screen and waits for any key
;********************************************
showTitle:
    call clearBuffer
    mov word [color], 12            ; neon green border
    mov ax, 76
    mov bx, 64
    mov cx, 168
    mov dx, 72
    call fillRect
    mov word [color], 0             ; inside of the box = sky color
    mov ax, 78
    mov bx, 66
    mov cx, 164
    mov dx, 68
    call fillRect
    mov word [color], 12
    mov si, strTitle
    mov ax, 120                     ; (320 - 10 letters * 8) / 2
    mov bx, 82
    call drawText
    mov word [color], 6
    mov si, strPress
    mov ax, 108                     ; (320 - 13 letters * 8) / 2
    mov bx, 108
    call drawText
    call presentFrame
    mov ah, 00h                     ; wait for a key
    int 16h
    ret