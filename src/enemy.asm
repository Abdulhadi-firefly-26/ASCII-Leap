;*********************************************
; Enemy Module - Patrol AI, Stomp/Hurt Collision, and Rendering
;********************************************
; enemyTable row format (10 bytes each):
;[si+0] = worldX
;[si+2] = worldY
;[si+4] = vx (-1 or +1)
;[si+6] = state (0 = dead, 1 = alive, 2 = squished)
;[si+8] = timer (frames left in squished state)
;********************************************

;********************************************
; Updates all enemies (patrols at 0.5 px/frame, turns at walls/edges)
;********************************************
updateEnemies:
    push ax
    push bx
    push si

    xor byte [enemyTick], 1         ; toggle every frame (move on odd frames)
    mov si, enemyTable

    ue_loop:
        cmp word [si], 0FFFFh
        jne ue_not_done
        jmp ue_done
    ue_not_done:

        mov ax, [si+6]                  ; state
        cmp ax, 0
        je ue_next
        cmp ax, 2
        je ue_squished

        ; --- state 1: alive ---
        cmp byte [enemyTick], 0         ; move every 2nd frame (~35 px/sec)
        je ue_next

        mov ax, [si]                    ; worldX
        add ax, [si+4]                  ; + vx
        mov [si], ax

        ; check level left/right boundaries
        cmp ax, 0
        jle ue_reverse
        mov bx, [levelWidth]
        sub bx, 12                      ; enemy width = 12
        cmp ax, bx
        jge ue_reverse

        ; check solidTable (pipes, blocks)
        call enemyHitsSolid
        cmp ax, 1
        jne ue_next

    ue_reverse:
        mov ax, [si+4]
        sub [si], ax                    ; undo step into wall
        neg ax                          ; flip direction
        mov [si+4], ax
        jmp ue_next

    ue_squished:
        dec word [si+8]
        jnz ue_next
        mov word [si+6], 0              ; remove after squish timer expires

    ue_next:
        add si, 10
        jmp ue_loop

    ue_done:
        pop si
        pop bx
        pop ax
ret

;********************************************
; Checks if enemy at [si] overlaps any solid in solidTable
; enemyHitsSolid(si = enemy row) -> ax = 1 if touching
;********************************************
enemyHitsSolid:
    push bx
    push di
    mov di, solidTable

    ehs_loop:
        cmp word [di], 0FFFFh
        je ehs_none
        cmp word [di+8], 4              ; ignore broken bricks
        je ehs_next

        ; enemyX < solidX + solidW
        mov bx, [di]
        add bx, [di+4]
        cmp [si], bx
        jge ehs_next

        ; enemyX + 12 > solidX
        mov bx, [si]
        add bx, 12
        cmp bx, [di]
        jle ehs_next

        ; enemyY < solidY + solidH
        mov bx, [di+2]
        add bx, [di+6]
        cmp [si+2], bx
        jge ehs_next

        ; enemyY + 12 > solidY
        mov bx, [si+2]
        add bx, 12
        cmp bx, [di+2]
        jle ehs_next

        mov ax, 1
        jmp ehs_done

    ehs_next:
        add di, 10
        jmp ehs_loop

    ehs_none:
        xor ax, ax
    ehs_done:
        pop di
        pop bx
ret

;********************************************
; Checks Mario vs. all alive enemies (Stomp or Hurt)
;********************************************
checkEnemyCollision:
    push ax
    push bx
    push si
    mov si, enemyTable

    cec_loop:
        cmp word [si], 0FFFFh
        jne cec_not_done
        jmp cec_done
    cec_not_done:

        cmp word [si+6], 1              ; only check alive enemies
        je cec_alive
        jmp cec_next
    cec_alive:

        ; AABB overlap: Mario (12x16) vs Enemy (12x12)
        mov ax, [si]
        add ax, 12
        cmp [playerX], ax
        jl cec_x1_ok
        jmp cec_next
    cec_x1_ok:

        mov ax, [playerX]
        add ax, 12
        cmp ax, [si]
        jg cec_x2_ok
        jmp cec_next
    cec_x2_ok:

        mov ax, [si+2]
        add ax, 12
        cmp [playerY], ax
        jl cec_y1_ok
        jmp cec_next
    cec_y1_ok:

        mov ax, [playerY]
        add ax, 16
        cmp ax, [si+2]
        jg cec_y2_ok
        jmp cec_next
    cec_y2_ok:

        ; --- overlap detected! Check if Mario is stomping from above ---
        cmp word [yVelocity], 0
        jle cec_hurt                    ; rising or flat -> Mario gets hurt

        mov ax, [playerY]
        add ax, 16                      ; Mario's feet
        mov bx, [si+2]
        add bx, 8                       ; top 8px of enemy = stomp zone
        cmp ax, bx
        jg cec_hurt

        ; --- STOMP ---
        mov word [si+6], 2              ; state = squished
        mov word [si+8], 20             ; stay flat for 20 frames
        mov word [yVelocity], -56       ; bounce Mario upward
        mov word [onGround], 0
        mov ax, 100                     ; +100 points
        call addScore
        jmp cec_next

    cec_hurt:
        ; Respawn Mario at start of level
        mov word [playerX], 20
        mov word [playerY], 0
        mov word [playerXSub], 320
        mov word [playerYSub], 0
        mov word [xVelocity], 0
        mov word [yVelocity], 0
        mov word [cameraX], 0
        jmp cec_done

    cec_next:
        add si, 10
        jmp cec_loop

    cec_done:
        pop si
        pop bx
        pop ax
ret

;********************************************
; Draws all active/squished enemies with horizontal screen clipping
;********************************************
drawEnemies:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    mov si, enemyTable

    de_loop:
        cmp word [si], 0FFFFh
        jne de_not_done
        jmp de_done
    de_not_done:

        mov ax, [si+6]
        cmp ax, 0
        jne de_visible
        jmp de_next
    de_visible:

        ; screenX = worldX - cameraX
        mov bx, [si]
        sub bx, [cameraX]
        cmp bx, -12                     ; completely off left edge
        jg de_left_ok
        jmp de_next
    de_left_ok:
        cmp bx, 320                     ; completely off right edge
        jl de_right_ok
        jmp de_next
    de_right_ok:

        ; pick sprite and height based on state
        cmp ax, 2
        je de_setup_flat
        mov dx, [si+2]                  ; y = enemyY
        mov cx, 12                      ; 12 rows tall
        push si
        mov si, goombaSprite
        jmp de_draw_rows

    de_setup_flat:
        mov dx, [si+2]
        add dx, 6                       ; sit flat on ground
        mov cx, 6                       ; 6 rows tall
        push si
        mov si, goombaFlatSprite

    de_draw_rows:
        ; bx = screenX, dx = screenY, cx = rows left, si = sprite ptr
        push cx
        mov ax, dx
        mov di, 320
        push dx
        mul di                          ; ax = screenY * 320
        pop dx
        mov di, ax                      ; di = row start offset
        mov cx, 12                      ; 12 columns wide
        push bx                         ; save start screenX

    de_draw_cols:
        lodsb                           ; al = pixel color
        cmp al, 0
        je de_skip_px
        cmp bx, 0                       ; clip left edge
        jl de_skip_px
        cmp bx, 320                     ; clip right edge
        jge de_skip_px
        mov [es:di + bx], al
    de_skip_px:
        inc bx
        loop de_draw_cols

        pop bx                          ; restore start screenX
        inc dx                          ; next screenY
        pop cx
        loop de_draw_rows

        pop si                          ; restore enemyTable pointer

    de_next:
        add si, 10
        jmp de_loop

    de_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
ret
