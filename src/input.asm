readKey:
    mov ah, 01h;       check if key entered to continue it running
    int 16h
    jz done2
    mov ah,00
    int 16h
    cmp ah, 01h
    jne notEsc
    jmp near end

jmp notEsc

done2:  ;i am doing this because it was giving short jump out of range error
    ret

notEsc:
    cmp ah,48h
    je moveUp
    cmp ah,4Bh
    je moveLeft
    cmp ah,4Dh
    je moveRight
    jmp done

    moveUp:;if upKey pressed and standing on something
        cmp word [onGround],1
        jne done
        mov ax,[jmpStrength]
        mov [yVelocity],ax
        mov word [onGround],0
        jmp done

    moveLeft:
        mov word [facing],1
        mov bx,[playerX];            remember old position
        sub word [playerX], 4
        cmp word [playerX], 0
        jge left_check
        mov word [playerX], 0
        left_check:
        call hitsSolid
        cmp ax,1
        jne done
        mov [playerX],bx;            touching something so go back
        jmp done

    moveRight:
        mov word [facing],0
        mov bx,[playerX];            remember old position
        add word [playerX], 4
        cmp word [playerX], 308;     320 - sprite width
        jle right_check
        mov word [playerX], 308
        right_check:
        call hitsSolid
        cmp ax,1
        jne done
        mov [playerX],bx;            touching something so go back
    done:
        ret
