;********************************************
; Goal Module - End Portal, Level Complete Check, and Ending Screen
;********************************************

; ---------- portal data ----------
portalX:  dw 924     ; world X of the portal (near the end of the level)
portalY:  dw 144     ; top of the portal (40px tall, sits on the ground)
winTimer:  dw 0       ; frames left for the "mario enters portal" pause

portalInset:  db 6,4,3,2,2,1,1,0,0,0   ; left/right inset of each 2px band (top half, mirrored for bottom)

strWin:  db 'LEVEL COMPLETE',0
strScoreLbl:   db 'SCORE',0
strExit: db 'PRESS ENTER',0

;********************************************
; Checks if Mario is standing inside the portal
; checkGoal() -> ax = 1 if reached
;********************************************
checkGoal:
    push bx
    xor ax, ax


        mov bx, [portalX]
        add bx, 14                  ; inner right edge of the portal
        cmp [playerX], bx
        jge goal_no
        mov bx, [playerX]
        add bx, 6                   ; half of mario has to be inside
        cmp bx, [portalX]
        jle goal_no
        mov bx, [portalY]
        add bx, 40                  ; bottom of the portal
        cmp [playerY], bx
        jge goal_no
        mov bx, [playerY]
        add bx, 16                  ; mario's feet
        cmp bx, [portalY]
        jle goal_no
        mov ax, 1

    goal_no:
        pop bx
ret

;********************************************
; Draws the glowing oval portal, 20x40, built from 2px bands
;********************************************
drawPortal:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    xor si, si                  ; band number 0..19

    portal_band:
        mov bx, si
        cmp bx, 10
        jl portal_half
        mov bx, 19
        sub bx, si                  ; bottom half mirrors the top half
    portal_half:
        mov al, [portalInset + bx]
        xor ah, ah
        mov di, ax                  ; di = inset of this band
        mov bx, si
        shl bx, 1
        add bx, [portalY]           ; bx = y of this band

        mov byte [color], 10        ; dark green outline
        mov ax, [portalX]
        sub ax, [cameraX]
        add ax, di
        mov cx, 20
        sub cx, di
        sub cx, di
        mov dx, 2
        call fillRect

        mov byte [color], 12        ; neon ring
        mov ax, [portalX]
        sub ax, [cameraX]
        add ax, di
        inc ax
        mov cx, 18
        sub cx, di
        sub cx, di
        call fillRect

        mov ax, [frameCount]        ; swirling core, bands flip color over time
        mov cl, 3
        shr ax, cl
        add ax, si
        mov byte [color], 6
        test al, 1
        jz portal_core
        mov byte [color], 11
    portal_core:
        mov ax, [portalX]
        sub ax, [cameraX]
        add ax, di
        add ax, 3
        mov cx, 14
        sub cx, di
        sub cx, di
        call fillRect

        inc si
        cmp si, 20
        jge portal_done
        jmp portal_band

    portal_done:
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
ret

;********************************************
; Mario vanishes into the portal, then the score screen is shown
;********************************************
gameWon:
    mov word [winTimer], 50

    win_vanish:
        inc word [frameCount]
        call clearBuffer
        call drawBackground
        call drawSolidStates
        call drawCoins
        call drawEnemies
        call drawPortal
        call drawHUD                ; no drawSprite here, mario is inside the portal
        call waitVsync
        call presentFrame
        dec word [winTimer]
        jnz win_vanish

        call clearBuffer
        call drawBackground
        call drawSolidStates
        call drawPortal

        mov word [color], 12        ; neon green border
        mov ax, 76
        mov bx, 64
        mov cx, 168
        mov dx, 72
        call fillRect
        mov word [color], 0         ; inside of the box = sky color
        mov ax, 78
        mov bx, 66
        mov cx, 164
        mov dx, 68
        call fillRect

        mov word [color], 12
        mov si, strWin
        mov ax, 104                 ; (320 - 14 letters * 8) / 2
        mov bx, 76
        call drawText

        mov word [color], 6
        mov si, strScoreLbl
        mov ax, 112
        mov bx, 96
        call drawText

        call scoreToStr
        mov word [color], 5         ; yellow score
        mov si, strScore
        mov ax, 160
        mov bx, 96
        call drawText

        mov word [color], 6
        mov si, strExit
        mov ax, 116                 ; (320 - 11 letters * 8) / 2
        mov bx, 116
        call drawText
        call presentFrame

    win_wait:
        cmp byte [keyState + 1Ch], 1    ; Enter exits
        je win_exit
        cmp byte [keyState + 01h], 1    ; Esc also exits
        je win_exit
        jmp win_wait

    win_exit:
jmp end
