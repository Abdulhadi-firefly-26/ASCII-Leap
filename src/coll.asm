testOverlap:;        si = one row of solidTable, ax comes back 1 if mario touches it
    push bx
    xor ax,ax
    mov bx,[si]
    add bx,[si+4];              x + width of the object
    cmp [playerX],bx;           is mario's left side before the object's right side
    jge no_touch
    mov bx,[playerX]
    add bx,12;                  mario's right side (sprite width)
    cmp bx,[si];                is it after the object's left side
    jle no_touch
    mov bx,[si+2]
    add bx,[si+6];              y + height of the object
    cmp [playerY],bx;           is mario's top before the object's bottom
    jge no_touch
    mov bx,[playerY]
    add bx,16;                  mario's feet (sprite height)
    cmp bx,[si+2];              are they below the object's top
    jle no_touch
    mov ax,1
    no_touch:
    pop bx
    ret

hitsSolid:;          ax comes back 1 if mario touches any solid object
    push si
    mov si,solidTable
    hit_loop:
    cmp word [si],0FFFFh
    je hit_none
    cmp word [si+8],4;          broken brick, ignore it
    je hit_next
    call testOverlap
    cmp ax,1
    je hit_found
    hit_next:
    add si,10
    jmp hit_loop
    hit_none:
    xor ax,ax
    hit_found:
    pop si
    ret

blockHit:;           si = the row that mario hit with his head
    push ax
    mov ax,[si+8]
    cmp ax,1
    je break_brick
    cmp ax,2
    je open_question
    jmp blockHit_end
    break_brick:
    mov word [si+8],4;          brick is gone
    jmp blockHit_end
    open_question:
    mov word [si+8],3;          becomes a used block
    inc word [coinCount]
    blockHit_end:
    pop ax
    ret
