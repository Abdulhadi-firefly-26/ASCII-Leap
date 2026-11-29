;********************************************
; Input Module - Keyboard Interrupt Handling
;********************************************

;********************************************
; Installs custom keyboard ISR (INT 09h) for real-time multi-key input
;********************************************
installKeyboard:
    push ax
    push bx
    push dx
    push es                     ; preserve es (back buffer segment)

    mov ax, 3509h               ; DOS get original INT 09h vector -> ES:BX
    int 21h
    mov [oldInt09Off], bx
    mov [oldInt09Seg], es

    mov dx, keyboardISR
    mov ax, 2509h               ; DOS set INT 09h vector -> DS:DX
    int 21h

    pop es
    pop dx
    pop bx
    pop ax
    ret

;********************************************
; Restores original BIOS keyboard handler before exiting
;********************************************
restoreKeyboard:
    push ax
    push dx
    push ds

    mov dx, [oldInt09Off]
    mov ds, [oldInt09Seg]
    mov ax, 2509h               ; restore BIOS keyboard handler before DOS exit
    int 21h

    pop ds
    pop dx
    pop ax
    ret

;********************************************
; Custom keyboard ISR - reads scancodes and updates keyState array
;********************************************
keyboardISR:
    push ax
    push bx
    push ds

    mov ax, cs                  ; ds may point to bufSeg/fontSeg when IRQ1 fires
    mov ds, ax

    in al, 60h                  ; read keyboard scancode
    cmp al, 0E0h                ; ignore extended prefix (arrow keys)
    je kbd_eoi
    cmp al, 0E1h                ; ignore pause prefix
    je kbd_eoi

    mov bl, al
    and bl, 7Fh                 ; scancode index (0..127)
    xor bh, bh
    test al, 80h                ; bit 7 set = key released
    jnz kbd_release
    mov byte [keyState + bx], 1
    jmp kbd_eoi

kbd_release:
    mov byte [keyState + bx], 0

kbd_eoi:
    mov al, 20h                 ; End-of-Interrupt to 8259A PIC
    out 20h, al

    pop ds
    pop bx
    pop ax
    iret