
bits 16
org 100h
jmp start

%include "data.asm"

start:
    mov ax, cs
    mov ds, ax
    cld
    call initializeGraphics
    call initFont
    call setPalette
    mov ax, cs
    add ax, 1000h
    mov [bufSeg], ax
    mov es, ax                   ; es = back buffer from now on
    call showTitle
    call installKeyboard        ; switch to real-time multi-key input after title

; Call subroutines to run game
main:
    cmp byte [keyState + 01h], 1 ; Esc key exits cleanly
    je end
    call updatePhysics
    call checkGoal
    cmp ax, 1
    jne keepPlaying
    jmp gameWon                 ; reached the portal
    
    keepPlaying:
        call updateTimer
        call clearBuffer
        call drawBackground
        call drawSolidStates
        call drawCoins
        call drawEnemies            
        call drawPortal
        call drawHUD
        call drawSprite
        call waitVsync
        call presentFrame
        jmp main


end:
    call restoreKeyboard        ; always restore BIOS INT 09h before exiting!
    mov ax, 0003h
    int 10h
    mov ax, 4C00h
    int 21h

%include "graph.asm"
%include "text.asm"
%include "input.asm"
%include "physics.asm"
%include "coll.asm"
%include "enemy.asm"
%include "goal.asm"

