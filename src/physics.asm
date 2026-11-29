;********************************************
; Physics Module - Player Movement, Collision, Camera, and Game Logic
;********************************************

;********************************************
; Main physics update - calls all sub-systems
;********************************************
updatePhysics:
    call updateHorizontal
    call updateVertical
    call checkCoins
    call updatePopCoin
    call updateEnemies
    call checkEnemyCollision  
    call updateCamera
    ret


; ---------- horizontal movement & flush wall collision ----------
;********************************************
; Handles horizontal input, acceleration, friction, and solid collision
;********************************************
updateHorizontal:
    ; check Left Arrow (4Bh) or A (1Eh) -> bl
    xor bl, bl
    cmp byte [keyState + 4Bh], 1
    je uh_left_on
    cmp byte [keyState + 1Eh], 1
    jne uh_check_right
uh_left_on:
    mov bl, 1

uh_check_right:
    ; check Right Arrow (4Dh) or D (20h) -> bh
    xor bh, bh
    cmp byte [keyState + 4Dh], 1
    je uh_right_on
    cmp byte [keyState + 20h], 1
    jne uh_input_done
uh_right_on:
    mov bh, 1

uh_input_done:
    cmp bl, bh                  ; both or neither pressed -> apply friction
    jne uh_has_input
    jmp uh_friction

uh_has_input:
    mov cx, [accelAir]
    cmp word [onGround], 1
    jne uh_accel_ready
    mov cx, [accelGround]
uh_accel_ready:
    cmp bl, 1
    je uh_go_left

    ; --- accelerate right ---
    mov word [facing], 0
    cmp word [xVelocity], 0
    jge uh_add_right
    add cx, [turnBonus]         ; snappy braking when reversing
uh_add_right:
    add [xVelocity], cx
    mov ax, [maxSpeedX]
    cmp [xVelocity], ax
    jle uh_clamp_r_ok
    mov [xVelocity], ax
uh_clamp_r_ok:
    jmp uh_move_x

uh_go_left:
    ; --- accelerate left ---
    mov word [facing], 1
    cmp word [xVelocity], 0
    jle uh_sub_left
    add cx, [turnBonus]
uh_sub_left:
    sub [xVelocity], cx
    mov ax, [maxSpeedX]
    neg ax
    cmp [xVelocity], ax
    jge uh_clamp_l_ok
    mov [xVelocity], ax
uh_clamp_l_ok:
    jmp uh_move_x

uh_friction:
    mov cx, [frictionAir]
    cmp word [onGround], 1
    jne uh_fric_ready
    mov cx, [frictionGround]
uh_fric_ready:
    mov ax, [xVelocity]
    cmp ax, 0
    je uh_move_x
    jg uh_fric_pos
    add ax, cx
    cmp ax, 0
    jle uh_fric_store
    xor ax, ax
    jmp uh_fric_store
uh_fric_pos:
    sub ax, cx
    cmp ax, 0
    jge uh_fric_store
    xor ax, ax
uh_fric_store:
    mov [xVelocity], ax

uh_move_x:
    mov ax, [xVelocity]
    cmp ax, 0
    jne uh_do_move
    ret

uh_do_move:
    add [playerXSub], ax
    mov ax, [playerXSub]
    mov cl, 4
    sar ax, cl
    mov [playerX], ax

    ; screen edge clamping
    cmp word [playerX], 0
    jge uh_check_right_edge
    mov word [playerX], 0
    mov word [playerXSub], 0
    mov word [xVelocity], 0
    ret

uh_check_right_edge:
    mov ax, [levelWidth]
    sub ax, 12                  ; max world X = levelWidth - sprite width
    cmp [playerX], ax
    jle uh_check_solids
    mov [playerX], ax
    mov cl, 4
    shl ax, cl
    mov [playerXSub], ax
    mov word [xVelocity], 0
    ret

uh_check_solids:
    mov si, solidTable
uh_solid_loop:
    cmp word [si], 0FFFFh
    je uh_done
    cmp word [si+8], 4          ; broken brick, ignore it
    je uh_solid_next
    call testOverlap
    cmp ax, 1
    jne uh_solid_next

    cmp word [xVelocity], 0
    jl uh_hit_left
    mov bx, [si]                ; moving right: snap flush to left wall
    sub bx, 12
    jmp uh_snap_x
uh_hit_left:
    mov bx, [si]                ; moving left: snap flush to right wall
    add bx, [si+4]
uh_snap_x:
    mov [playerX], bx
    mov cl, 4
    shl bx, cl
    mov [playerXSub], bx
    mov word [xVelocity], 0
    ret

uh_solid_next:
    add si, 10
    jmp uh_solid_loop
uh_done:
    ret

; ---------- vertical movement, jump feel & collision ----------
;********************************************
; Handles vertical movement, jumping, gravity, and ground/block collision
;********************************************
updateVertical:
    ; 1. Read Jump: Up Arrow (48h), W (11h), or Space (39h)
    xor al, al
    cmp byte [keyState + 48h], 1
    je uv_jump_down
    cmp byte [keyState + 11h], 1
    je uv_jump_down
    cmp byte [keyState + 39h], 1
    jne uv_jump_checked
uv_jump_down:
    mov al, 1
uv_jump_checked:
    ; edge detection: only a fresh press arms jump buffer
    cmp al, 1
    jne uv_save_prev
    cmp byte [jumpPrev], 0
    jne uv_save_prev
    mov word [jumpBuffer], 6
uv_save_prev:
    mov [jumpPrev], al

    ; 2. Coyote time update
    cmp word [onGround], 1
    jne uv_dec_coyote
    mov word [coyoteTimer], 6
    jmp uv_try_jump
uv_dec_coyote:
    cmp word [coyoteTimer], 0
    je uv_try_jump
    dec word [coyoteTimer]

uv_try_jump:
    ; 3. Execute jump if buffered and within coyote window
    cmp word [jumpBuffer], 0
    je uv_apply_grav
    cmp word [coyoteTimer], 0
    je uv_dec_buffer
    mov ax, [jmpStrength]
    mov [yVelocity], ax
    mov word [onGround], 0
    mov word [coyoteTimer], 0
    mov word [jumpBuffer], 0
    jmp uv_apply_grav

uv_dec_buffer:
    dec word [jumpBuffer]

uv_apply_grav:
    ; 4. Variable jump height & asymmetric gravity
    cmp word [yVelocity], 0
    jge uv_grav_fall
    cmp byte [jumpPrev], 1
    je uv_grav_up
    mov bx, [gravityCut]        ; jump released early -> crisp short hop
    jmp uv_add_grav
uv_grav_up:
    mov bx, [gravityUp]         ; jump held -> full arc
    jmp uv_add_grav
uv_grav_fall:
    mov bx, [gravityFall]       ; heavier fall

uv_add_grav:
    add [yVelocity], bx
    mov ax, [maxFallSpeed]
    cmp [yVelocity], ax
    jle uv_vel_ok
    mov [yVelocity], ax
uv_vel_ok:

    ; 5. Apply vertical velocity (save movement direction in dx)
    mov word [onGround], 0
    mov dx, [yVelocity]
    add [playerYSub], dx
    mov ax, [playerYSub]
    mov cl, 4
    sar ax, cl
    mov [playerY], ax

    ; prevent negative Y from wrapping video memory in drawSprite
    cmp word [playerY], 0
    jge uv_check_solids
    mov word [playerY], 0
    mov word [playerYSub], 0
    cmp word [yVelocity], 0
    jge uv_check_solids
    mov word [yVelocity], 0

uv_check_solids:
    mov si, solidTable
uv_solid_loop:
    cmp word [si], 0FFFFh
    je uv_solid_done
    cmp word [si+8], 4          ; broken brick, ignore it
    je uv_solid_next
    call testOverlap
    cmp ax, 1
    jne uv_solid_next

    cmp dx, 0                   ; test original velocity direction
    jl uv_hit_head
    ; falling: land on top of solid
    mov bx, [si+2]
    sub bx, 16
    mov [playerY], bx
    mov cl, 4
    shl bx, cl
    mov [playerYSub], bx
    mov word [yVelocity], 0
    mov word [onGround], 1
    jmp uv_solid_done

uv_hit_head:
    ; rising: bump head on bottom of solid
    mov bx, [si+2]
    add bx, [si+6]
    mov [playerY], bx
    mov cl, 4
    shl bx, cl
    mov [playerYSub], bx
    mov word [yVelocity], 0
    call blockHit
    jmp uv_solid_done

uv_solid_next:
    add si, 10
    jmp uv_solid_loop
uv_solid_done:

    ; 6. Ground collision
    mov bx, [groundY]
    sub bx, 16
    cmp [playerY], bx
    jl uv_ground_probe
    mov [playerY], bx
    mov cl, 4
    shl bx, cl
    mov [playerYSub], bx
    mov word [yVelocity], 0
    mov word [onGround], 1
    ret

uv_ground_probe:
    ; 7. 1-pixel probe below feet eliminates sub-pixel onGround flicker on blocks
    cmp word [onGround], 1
    je uv_done
    cmp word [yVelocity], 0
    jl uv_done
    inc word [playerY]
    call hitsSolid
    dec word [playerY]
    cmp ax, 1
    jne uv_done
    mov bx, [playerY]
    mov cl, 4
    shl bx, cl
    mov [playerYSub], bx
    mov word [yVelocity], 0
    mov word [onGround], 1

uv_done:
    ret

;********************************************
; Updates frame counter and decrements time limit
; Runs at ~70 FPS, so 70 frames = 1 second
;********************************************
updateTimer:
    inc word [frameCount]
    cmp word [frameCount], 70
    jl timerDone
    mov word [frameCount], 0
    cmp word [timeLeft], 0
    je timerDone
    dec word [timeLeft]
timerDone:
    ret


;********************************************
; Camera follows player with deadzone scrolling
;********************************************
updateCamera:
    mov ax, [playerX]
    sub ax, [cameraX]           ; ax = player's screen X

    cmp ax, 150                 ; past right deadzone -> scroll right
    jg uc_scroll_right
    cmp ax, 100                 ; past left deadzone -> scroll left
    jl uc_scroll_left
    ret

uc_scroll_right:
    mov ax, [playerX]
    sub ax, 150
    jmp uc_clamp

uc_scroll_left:
    mov ax, [playerX]
    sub ax, 100

uc_clamp:
    cmp ax, 0
    jge uc_check_max
    xor ax, ax                  ; stop at left edge of level
    jmp uc_store

uc_check_max:
    mov bx, [levelWidth]
    sub bx, 320                 ; stop at right edge of level
    cmp ax, bx
    jle uc_store
    mov ax, bx

uc_store:
    mov [cameraX], ax
    ret

;********************************************
; Updates pop-up coin animation from ? blocks
;********************************************
updatePopCoin:
    cmp word [popCoinTimer], 0
    je upc_done
    dec word [popCoinTimer]
    dec word [popCoinY]         ; float coin upward 1px per frame
upc_done:
    ret


