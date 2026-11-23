applyGravity:
    mov bx,[gravity]
    add [yVelocity],bx
    mov bx,[yVelocity]
    add [playerY],bx

    mov bx,[groundY];
    sub bx,16;--------------------   adjust accordingly

    cmp [playerY],bx;if playerY<=groundValue------------------------------
    jl stillInAir
    mov word [is_Jumping],0
    mov [playerY],bx
    mov word [yVelocity],0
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
