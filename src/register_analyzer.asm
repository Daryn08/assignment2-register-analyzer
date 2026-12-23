; ============================================================
; register_analyzer.asm - Assignment 2
; Registers, addressing modes, processor flags, bitwise operations
; NASM (Intel syntax), x86-64, SASM. No input/output:
; the results are checked in the debugger.
; ============================================================

default rel                         ; use RIP-relative addresses for labels

section .data
    value_a     dq 100
    value_b     dq 250
    value_c     dq 500
    byte_data   db 0x3A
    word_data   dw 0x1234

    numbers     dq 10, 20, 30, 40, 50   ; 5 elements, 8 bytes each

    bit_a       db 0x3C             ; 0011 1100
    bit_b       db 0x0F             ; 0000 1111

section .bss
    ; RAX experiment: full RAX after every change
    rax_original    resq 1
    rax_after_al    resq 1
    rax_after_ax    resq 1
    rax_after_eax   resq 1

    ; array elements read with different addressing modes
    direct_first    resq 1          ; numbers[0]
    indirect_first  resq 1          ; numbers[0]
    indexed_third   resq 1          ; numbers[2]
    indexed_fourth  resq 1          ; numbers[3]
    disp_second     resq 1          ; numbers[1]
    disp_third      resq 1          ; numbers[2]
    disp_fifth      resq 1          ; numbers[4]

    ; results of the flag experiments
    zero_result     resq 1
    borrow_result   resw 1
    overflow_result resb 1

    ; results of the bitwise operations
    and_result      resb 1
    or_result       resb 1
    xor_result      resb 1
    not_result      resb 1

section .text
global main

main:
    push rbp
    mov  rbp, rsp                   ; for correct debugging
    push rbx                        ; RBX must be restored before return
    sub  rsp, 8                     ; keep the stack aligned to 16 bytes

; ---------- 1A, Task 1: register assignment ----------
    mov  rax, [value_a]             ; RAX = 100 (0x64)
    mov  rbx, [value_b]             ; RBX = 250 (0xFA)
    mov  rcx, [value_c]             ; RCX = 500 (0x1F4)
    mov  al, [byte_data]            ; only the low byte changes: RAX = 0x3A
    xor  edx, edx                   ; clear RDX, because DX is only 16 bits of it
    mov  dx, [word_data]            ; DX = 0x1234

; ---------- 1A, Task 2: register relationships ----------
    mov  rax, 0x123456789ABCDEF0    ; EAX=9ABCDEF0 AX=DEF0 AH=DE AL=F0
    mov  [rax_original], rax
    mov  rbx, rax                   ; same start value for the other registers
    mov  rcx, rax
    mov  rdx, rax

    mov  al, 0x55                   ; changes bits 0-7 only
    mov  [rax_after_al], rax        ; 0x123456789ABCDE55
    mov  ax, 0x1122                 ; changes bits 0-15 only
    mov  [rax_after_ax], rax        ; 0x123456789ABC1122
    mov  eax, 0xAABBCCDD            ; 32-bit write also clears bits 32-63
    mov  [rax_after_eax], rax       ; 0x00000000AABBCCDD

    ; RBX, RCX and RDX follow the same rules
    mov  bl, 0x55                   ; RBX = 0x123456789ABCDE55
    mov  bh, 0x66                   ; RBX = 0x123456789ABC6655
    mov  cx, 0x1122                 ; RCX = 0x123456789ABC1122
    mov  edx, 0xAABBCCDD            ; RDX = 0x00000000AABBCCDD

; ---------- 2A: register and immediate addressing ----------
    mov  rax, rbx                   ; register operand -> register
    mov  rcx, 100                   ; immediate operand (decimal)
    mov  rdx, 0x1234                ; immediate operand (hex)

; ---------- 2B: memory addressing ----------
    ; Task 1: direct - the label itself is the address
    mov  rax, [numbers]             ; RAX = 10
    mov  [direct_first], rax

    ; Task 2: register indirect - the address is in RBX
    lea  rbx, [numbers]             ; RBX = address of the array, not its value
    mov  rax, [rbx]                 ; RAX = 10
    mov  [indirect_first], rax

    ; Task 3: based-indexed - base + index*8
    mov  rcx, 2
    mov  rax, [rbx + rcx*8]         ; numbers[2] = 30
    mov  [indexed_third], rax
    mov  rcx, 3
    mov  rax, [rbx + rcx*8]         ; numbers[3] = 40
    mov  [indexed_fourth], rax

    ; Task 4: displacement and indexed
    mov  rax, [rbx + 8]             ; base + disp: numbers[1] = 20
    mov  [disp_second], rax
    mov  rcx, 1
    mov  rax, [rbx + rcx*8 + 8]     ; 1*8 + 8 = 16 bytes: numbers[2] = 30
    mov  [disp_third], rax
    mov  rcx, 2
    mov  rax, [rbx + rcx*8 + 16]    ; 2*8 + 16 = 32 bytes: numbers[4] = 50
    mov  [disp_fifth], rax

; ---------- 3: processor flags ----------
; Put a breakpoint on the MOV after each operation.
; MOV does not change the flags.
    mov  rax, 25
    sub  rax, 25                    ; 0      -> ZF=1 CF=0 SF=0 OF=0
    mov  [zero_result], rax

    mov  ax, 3
    sub  ax, 5                      ; 0xFFFE -> ZF=0 CF=1 SF=1 OF=0
    mov  [borrow_result], ax

    mov  al, 127
    add  al, 1                      ; 0x80   -> ZF=0 CF=0 SF=1 OF=1
    mov  [overflow_result], al

; ---------- 4: bitwise operations ----------
    mov  al, [bit_a]
    and  al, [bit_b]                ; 1 only if both bits are 1 -> 0x0C
    mov  [and_result], al

    mov  al, [bit_a]
    or   al, [bit_b]                ; 1 if at least one bit is 1 -> 0x3F
    mov  [or_result], al

    mov  al, [bit_a]
    xor  al, [bit_b]                ; 1 if the bits are different -> 0x33
    mov  [xor_result], al

    mov  al, [bit_a]
    not  al                         ; flips every bit -> 0xC3, flags unchanged
    mov  [not_result], al

; ---------- end ----------
    xor  eax, eax                   ; return 0
    add  rsp, 8
    pop  rbx
    pop  rbp
    ret
