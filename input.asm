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
