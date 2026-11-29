;********************************************
; Collision Module - Overlap Testing, Solid Detection, Scoring, and Block Interaction
;********************************************

;********************************************
; Tests if Mario overlaps with a solid object
; testOverlap(si = solidTable row) -> ax = 1 if touching
;********************************************
testOverlap:
    push bx
    xor ax, ax
    mov bx, [si]
    add bx, [si+4]              ; x + width of the object
    cmp [playerX], bx           ; is mario's left side before the object's right side


    jge no_touch
    mov bx, [playerX]
    add bx, 12                  ; mario's right side (sprite width)
    cmp bx, [si]                ; is it after the object's left side


    jle no_touch
    mov bx, [si+2]
    add bx, [si+6]              ; y + height of the object
    cmp [playerY], bx           ; is mario's top before the object's bottom


    jge no_touch
    mov bx, [playerY]
    add bx, 16                  ; mario's feet (sprite height)
    cmp bx, [si+2]              ; are they below the object's top
    jle no_touch
    mov ax, 1

    no_touch:
        pop bx
ret

;********************************************
; Checks if Mario touches any solid object
; hitsSolid() -> ax = 1 if touching any solid
;********************************************
hitsSolid:
    push si
    mov si, solidTable

    hit_loop:
        cmp word [si], 0FFFFh
        je hit_none
        cmp word [si+8], 4          ; broken brick, ignore it
        je hit_next
        call testOverlap
        cmp ax, 1
        je hit_found

        hit_next:
            add si, 10
            jmp hit_loop

    hit_none:
        xor ax, ax

    hit_found:
        pop si
ret

;********************************************
; Adds points to score with saturation at 65535
; addScore(ax = points)
;********************************************
addScore:
    add [score], ax
    jnc addScore_done
    mov word [score], 65535     ; cap at max 16-bit value instead of wrapping

    addScore_done:
ret

;********************************************
; Adds a coin, wraps at 100 with 1000 point bonus
;********************************************
addCoin:
    push ax
    inc word [coinCount]
    cmp word [coinCount], 100
    jl addCoin_done
    mov word [coinCount], 0
    mov ax, 1000
    call addScore

    addCoin_done:
        pop ax
ret

;********************************************
; Handles hitting a block from below (question/brick)
; blockHit(si = solidTable row that was hit)
;********************************************
blockHit:
    push ax
    mov ax, [si+8]
    cmp ax, 1
    je break_brick
    cmp ax, 2
    je open_question
    jmp blockHit_end

    break_brick:
        mov word [si+8], 4          ; brick is gone
        mov ax, 50                  ; +50 points for breaking a brick
        call addScore
        jmp blockHit_end

    open_question:
        mov word [si+8], 3          ; becomes a used block
        call addCoin
        mov ax, 200                 ; +200 points for ? block coin
        call addScore
        mov ax, [si]                ; spawn pop-up coin centered above block
        add ax, 5
        mov [popCoinX], ax
        mov ax, [si+2]
        sub ax, 12
        mov [popCoinY], ax
        mov word [popCoinTimer], 18

    blockHit_end:
        pop ax
ret

;********************************************
; Collects any active floating coin overlapping Mario
;********************************************
checkCoins:
    push ax
    push si
    mov si, coinTable
    
    cc_loop:
        cmp word [si], 0FFFFh
        je cc_done
        cmp word [si+4], 0          ; already collected
        je cc_next

        mov ax, [si]
        add ax, 8                   ; coin width = 8
        cmp [playerX], ax
        jge cc_next
        mov ax, [playerX]
        add ax, 12                  ; mario width = 12
        cmp ax, [si]
        jle cc_next

        mov ax, [si+2]
        add ax, 10                  ; coin height = 10
        cmp [playerY], ax
        jge cc_next
        mov ax, [playerY]
        add ax, 16                  ; mario height = 16
        cmp ax, [si+2]
        jle cc_next

        mov word [si+4], 0          ; mark coin collected
        call addCoin
        mov ax, 100                 ; +100 points per floating coin
        call addScore

    cc_next:
        add si, 6
        jmp cc_loop
    cc_done:
        pop si
        pop ax
ret