;********************************************
; Graphics Module - Screen Setup, Drawing Primitives, and Scene Rendering
;********************************************

; ---------- screen setup ----------
;********************************************
; Initializes VGA mode 13h (320x200, 256 colors)
;********************************************
initializeGraphics:
    mov ax, 13h
    int 10h
ret

;********************************************
; Sets up the VGA palette from the palette table
;********************************************
setPalette:
    mov dx, 3C8h
    xor al, al
    out dx, al
    inc dx
    mov si, palette
    mov cx, 39              ; 13 colors * 3
    pal_loop:
        lodsb
        out dx, al
        loop pal_loop
ret

; ---------- every frame ----------
;********************************************
; Clears the back buffer to color 0 (sky)
;********************************************
clearBuffer:
    xor di, di
    xor ax, ax              ; color 0 = sky
    mov cx, 32000
    rep stosw
ret

;********************************************
; Waits for vertical retrace to avoid tearing
;********************************************
waitVsync:
    mov dx, 3DAh
    wait_end:
        in al, dx
        test al, 8
        jnz wait_end
    wait_start:
        in al, dx
        test al, 8
        jz wait_start
ret

;********************************************
; Copies back buffer to video memory (screen)
;********************************************
presentFrame:
    push ds
    push es
    mov ax, [bufSeg]
    mov ds, ax              ; source = back buffer
    mov ax, 0A000h
    mov es, ax              ; destination = screen
    xor si, si
    xor di, di
    mov cx, 32000
    rep movsw
    pop es
    pop ds
ret

; ---------- basic shape (with horizontal screen clipping) ----------
;********************************************
; Draws a filled rectangle with horizontal clipping
; fillRect(ax=screenX, bx=y, cx=width, dx=height, [color])
;********************************************
fillRect:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    cmp ax, 320
    jge fill_done                   ; completely off right edge
    cmp ax, 0
    jge fill_clip_right
    add cx, ax                      ; trim overhanging left pixels
    cmp cx, 0
    jle fill_done                   ; completely off left edge
    xor ax, ax                      ; clamp start to x = 0

    fill_clip_right:
        mov si, ax
        add si, cx
        cmp si, 320
        jle fill_start
        mov cx, 320                     ; trim overhanging right pixels
        sub cx, ax
        cmp cx, 0
        jle fill_done

    fill_start:
        mov [rectW], cx
        mov si, dx                      ; row count
        mov di, ax                      ; clipped x
        mov ax, bx                      ; y
        mov dx, 320
        mul dx                          ; offset = y * 320 + x
        add di, ax
        mov al, [color]

    fill_row:
        mov cx, [rectW]
        push di
        rep stosb                       ; fast fill row into es:di (back buffer)
        pop di
        add di, 320
        dec si
        jnz fill_row

    fill_done:
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
ret

;********************************************
; Draws the static background scenery (clouds, hills, pipes, ground)
;********************************************
drawBackground:
    mov si, sceneTable

    scene_loop:
        cmp word [si], 0FFFFh
        je scene_done
        mov ax, [si]
        sub ax, [cameraX]               ; convert world X -> screen X
        mov bx, [si+2]
        mov cx, [si+4]
        mov dx, [si+6]
        mov di, [si+8]
        mov [color], di
        call fillRect
        add si, 10
        jmp scene_loop
    scene_done:

        ; scrolling mortar lines aligned to world 16px brick grid
        mov ax, [cameraX]
        and ax, 15
        neg ax                          ; starts between -15 and 0
        mov si, ax
    mortar_loop:
        mov byte [color], 9
        mov ax, si
        mov bx, [groundY]
        mov cx, 1
        mov dx, 7
        call fillRect
        mov ax, si
        add ax, 8                       ; second row shifted by half a brick
        mov bx, 192
        mov cx, 1
        mov dx, 8
        call fillRect
        add si, 16
        cmp si, 320
        jl mortar_loop
ret

;********************************************
; Draws the HUD (score, coins, world, time)
;********************************************
drawHUD:
    mov byte [color], 12            ; neon green text
    mov si, strTitle
    mov ax, 16
    mov bx, 8
    call drawText

    call scoreToStr

    mov si, strScore
    mov ax, 16
    mov bx, 16
    call drawText
    mov si, strX
    mov ax, 112
    mov bx, 16
    call drawText
    mov ax, [coinCount]
    call numToStr
    mov si, numStr+1                ; skip the hundreds digit, only 2 digits shown
    mov ax, 120
    mov bx, 16
    call drawText
    mov si, strWorld
    mov ax, 176
    mov bx, 8
    call drawText
    mov si, strLevel
    mov ax, 184
    mov bx, 16
    call drawText
    mov si, strTime
    mov ax, 256
    mov bx, 8
    call drawText
    mov ax, [timeLeft]
    call numToStr
    mov si, numStr
    mov ax, 264
    mov bx, 16
    call drawText

    mov byte [color], 5             ; small coin next to the x00
    mov ax, 104
    mov bx, 16
    mov cx, 4
    mov dx, 8
    call fillRect
ret

;********************************************
; Draws Mario sprite with horizontal flip support
;********************************************
drawSprite:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    mov si, marioSprite
    mov bx, 0                       ; row number

    sprite_row:
        mov ax, [playerY]
        add ax, bx
        mov dx, 320
        mul dx
        mov dx, [playerX]
        sub dx, [cameraX]               ; convert world X -> screen X
        add ax, dx
        mov di, ax
        push si
        mov dx, 1                       ; read row forward
        cmp word [facing], 0
        je sprite_go
        add si, 11                      ; looking left -> read row backwards
        mov dx, -1
    sprite_go:
        mov cx, 12                      ; sprite width
    sprite_col:
        mov al, [si]
        add si, dx
        cmp al, 0
        je sprite_skip
        mov [es:di], al
    sprite_skip:
        inc di
        loop sprite_col
        pop si
        add si, 12
        inc bx
        cmp bx, 16                      ; sprite height
        jl sprite_row
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
ret

;********************************************
; Draws solid blocks that have been hit (used/broken)
;********************************************
drawSolidStates:
    mov si, solidTable
    state_loop:

        cmp word [si], 0FFFFh
        je state_done
        mov ax, [si+8]
        cmp ax, 3
        je state_used
        cmp ax, 4
        je state_gone
        jmp state_next
    state_used:
        mov word [color], 4             ; used block = plain brown
        jmp state_draw
    state_gone:
        mov word [color], 0             ; broken brick = sky color
    state_draw:
        mov ax, [si]
        sub ax, [cameraX]               ; convert world X -> screen X
        mov bx, [si+2]
        mov cx, [si+4]
        mov dx, [si+6]
        call fillRect
    state_next:
        add si, 10
        jmp state_loop
    state_done:
ret

;********************************************
; Draws floating collectible coins with spin animation
;********************************************
drawCoins:
    push ax
    push bx
    push cx
    push dx
    push si

        mov si, coinTable
    dc_loop:
        cmp word [si], 0FFFFh
        je dc_pop
        cmp word [si+4], 0              ; skip collected coins
        je dc_next

        mov ax, [si]
        sub ax, [cameraX]               ; world X -> screen X
        mov bx, [si+2]

        test word [frameCount], 16      ; simple spin shimmer every 16 frames
        jnz dc_narrow

        ; wide coin frame (6x10)
        mov byte [color], 5             ; yellow
        inc ax                          ; center inside 8px hitbox
        mov cx, 6
        mov dx, 10
        call fillRect
        mov byte [color], 4             ; brown inner detail
        add ax, 2
        add bx, 2
        mov cx, 2
        mov dx, 6
        call fillRect
        jmp dc_next

    dc_narrow:
        ; narrow coin frame (4x10)
        mov byte [color], 5             ; yellow
        add ax, 2
        mov cx, 4
        mov dx, 10
        call fillRect
        mov byte [color], 6             ; pale shine
        inc ax
        add bx, 2
        mov cx, 1
        mov dx, 6
        call fillRect

    dc_next:
        add si, 6
        jmp dc_loop

    dc_pop:
        cmp word [popCoinTimer], 0
        je dc_done
        mov byte [color], 5
        mov ax, [popCoinX]
        sub ax, [cameraX]
        mov bx, [popCoinY]
        mov cx, 6
        mov dx, 10
        call fillRect
        mov byte [color], 4
        add ax, 2
        add bx, 2
        mov cx, 2
        mov dx, 6
        call fillRect

    dc_done:
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
ret