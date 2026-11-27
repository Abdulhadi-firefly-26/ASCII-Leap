applyGravity:
    mov word [onGround],0;      will be set to 1 again if we land on something
    mov bx,[gravity]
    add [yVelocity],bx
    mov bx,[yVelocity]
    add [playerY],bx

    mov si,solidTable
    solid_loop:
    cmp word [si],0FFFFh
    je solid_done
    cmp word [si+8],4;          broken brick, ignore it
    je solid_next
    call testOverlap
    cmp ax,1
    jne solid_next
    cmp word [yVelocity],0
    jl hitHead
    mov bx,[si+2];              falling: stand on top of it
    sub bx,16
    mov [playerY],bx
    mov word [yVelocity],0
    mov word [onGround],1
    jmp solid_next
    hitHead:;                   going up: bump head on the bottom of it
    mov bx,[si+2]
    add bx,[si+6]
    mov [playerY],bx
    mov word [yVelocity],0
    call blockHit
    solid_next:
    add si,10
    jmp solid_loop
    solid_done:

    mov bx,[groundY];
    sub bx,16;--------------------   adjust accordingly

    cmp [playerY],bx;if playerY<=groundValue------------------------------
    jl stillInAir
    mov [playerY],bx
    mov word [yVelocity],0
    mov word [onGround],1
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
