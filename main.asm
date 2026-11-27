bits 16
org 100h
jmp start

%include "data.asm"

start:
    mov ax,cs;no purpose just for explicit initilailzation
    mov ds,ax
    cld
    call initializeGraphics
    call initFont
    call setPalette
    mov ax,cs;           back buffer is too big for this segment so it goes in the next one
    add ax,1000h
    mov [bufSeg],ax
    mov es,ax;           es = back buffer from now on
    call showTitle

main:
    call readKey
    call applyGravity
    call updateTimer
    call clearBuffer
    call drawBackground
    call drawSolidStates
    call drawHUD
    call drawSprite
    call waitVsync
    call presentFrame
    ;further functions
    jmp main

end:
    mov ax,0003h
    int 10h
    mov ax,4C00h
    int 21h

%include "title.asm"
%include "graph.asm"   ;graphics.asm
%include "text.asm"
%include "input.asm"
%include "physics.asm"
%include "coll.asm"  ;collision.asm
%include "draw.asm"
