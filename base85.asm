BITS 64
default rel

; ==========================================
; COMPONENT IDENTIFIERS — 3 BITS
; ==========================================

REL_PYTHON      equ 0b000
REL_CLAUDE      equ 0b001
REL_DEBIAN      equ 0b010
REL_UBUNTU      equ 0b011
REL_LINUX       equ 0b100
REL_X86_64      equ 0b101
REL_GIT         equ 0b110
REL_HEAD        equ 0b111

component_mask  equ 0b111
component_count equ 8

; ==========================================
; DIRECTION
; ==========================================

LEFT            equ 0b0
RIGHT           equ 0b1

RTL             equ 0b0
LTR             equ 0b1

; ==========================================
; EQUALITY — BIT PRESENCE
; ==========================================

neither         equ 0b00
lsb_only        equ 0b01
msb_only        equ 0b10
msb_and_lsb     equ 0b11

result_zero     equ 0b000
result_one      equ 0b001
result_pi       equ 0b010
result_reserved equ 0b111

section .rodata

; ==========================================
; ANALYTICAL EQUALITY
; ==========================================

equality_lut:

    db result_reserved     ; 00
    db result_zero         ; 01
    db result_pi           ; 10
    db result_one          ; 11

symbol_pi:      db 0xCF, 0x80, 0
symbol_zero:    db "0", 0
symbol_one:     db "1", 0

; ==========================================
; MIRROR RELATIONS
; ==========================================

mirror_relations:

    db 2, 3
    db 1, 3
    db 1, 6

mirror_relations_end:

mirror_size equ 2

mirror_count equ \
    (mirror_relations_end - mirror_relations) / mirror_size

; ==========================================
; EQUALITY — RELATION REPETITION
; ==========================================

equality_relations:

    db 2, 3
    db 1, 3
    db 1, 6

    db 1, 0               ; PI
    db 0, 1               ; ZERO
    db 1, 1               ; ONE

equality_relations_end:

; ==========================================
; LOCAL IDENTITY
;
; SELF | MSB NEIGHBOR | LSB NEIGHBOR
;
; 3 bytes per record
; ==========================================

%macro local_identity 1

    db (%1) & component_mask
    db ((%1) + 7) & component_mask
    db ((%1) + 1) & component_mask

%endmacro

identities:

identity_python:
    local_identity REL_PYTHON

identity_claude:
    local_identity REL_CLAUDE

identity_debian:
    local_identity REL_DEBIAN

identity_ubuntu:
    local_identity REL_UBUNTU

identity_linux:
    local_identity REL_LINUX

identity_x86_64:
    local_identity REL_X86_64

identity_git:
    local_identity REL_GIT

identity_head:
    local_identity REL_HEAD

identities_end:

identity_size   equ 3

offset_self     equ 0
offset_msb      equ 1
offset_lsb      equ 2

; ==========================================
; RELATION FORMAT
;
; SOURCE | TARGET | REFERENCE
;
; 3 + 3 + 3 bits
; ==========================================

%macro relation_word 3

    dw (((%1) & 0b111) << 6) | \
       (((%2) & 0b111) << 3) | \
        ((%3) & 0b111)

%endmacro

packed_relations:

    relation_word REL_PYTHON, REL_DEBIAN, REL_LINUX
    relation_word REL_CLAUDE, REL_UBUNTU, REL_LINUX

    relation_word REL_DEBIAN, REL_LINUX, REL_X86_64
    relation_word REL_UBUNTU, REL_LINUX, REL_X86_64

    relation_word REL_PYTHON, REL_GIT, REL_HEAD
    relation_word REL_CLAUDE, REL_GIT, REL_HEAD

    relation_word REL_DEBIAN, REL_GIT, REL_HEAD
    relation_word REL_UBUNTU, REL_GIT, REL_HEAD

    relation_word REL_LINUX, REL_GIT, REL_HEAD
    relation_word REL_X86_64, REL_GIT, REL_HEAD

packed_relations_end:

packed_size equ 2

packed_count equ \
    (packed_relations_end - packed_relations) / packed_size

; ==========================================
; COMMON RELATIONS
; ==========================================

common_linux:
    relation_word REL_DEBIAN, REL_UBUNTU, REL_LINUX

common_git:
    relation_word REL_PYTHON, REL_CLAUDE, REL_GIT

common_head:
    relation_word REL_PYTHON, REL_CLAUDE, REL_HEAD

; ==========================================
; SYMBOLIC REFERENCES
; ==========================================

python:     db "python3", 0
claude:     db "claude", 0
debian:     db "Debian", 0
ubuntu:     db "Ubuntu", 0
linux:      db "Linux", 0
x86_64:     db "x86_64", 0
git:        db "/usr/bin/git", 0
head:       db ".git/HEAD", 0

; ==========================================
; INDEPENDENT LOGICAL CWD
; ==========================================

cwd_python:     db "/python", 0
cwd_claude:     db "/claude", 0
cwd_debian:     db "/debian", 0
cwd_ubuntu:     db "/ubuntu", 0
cwd_linux:      db "/linux", 0
cwd_x86_64:     db "/x86_64", 0
cwd_git:        db "/git", 0
cwd_head:       db "/head", 0

; ==========================================
; RUNNER — UNRESOLVED
; ==========================================

runs_on:
    db 0x00

; ==========================================
; RELATION MASKS
; ==========================================

source_mask     equ 0b111000000
target_mask     equ 0b000111000
reference_mask  equ 0b000000111

section .text


; ==========================================
; LTR — APPEND BIT
; ==========================================

%macro ltr 2

    shl %1, 1
    or  %1, %2

%endmacro

; ==========================================
; RTL — REMOVE RIGHT BIT
; Removed bit remains in CF
; ==========================================

%macro rtl 1

    shr %1, 1

%endmacro

; ==========================================
; MULTIPLICATION BY 2
; ==========================================

%macro multiply_by_2 1

    shl %1, 1

%endmacro

; ==========================================
; ENCODE RELATION
;
; INPUT:
;   DL = SOURCE
;   CL = TARGET
;   AL = REFERENCE
;
; OUTPUT:
;   AX = packed relation
; ==========================================

encode_relation:

    movzx edx, dl
    movzx ecx, cl
    movzx eax, al

    and edx, component_mask
    and ecx, component_mask
    and eax, component_mask

    shl edx, 6
    shl ecx, 3

    or eax, edx
    or eax, ecx

    ret

; ==========================================
; DECODE RELATION
;
; INPUT:
;   AX = packed relation
;
; OUTPUT:
;   DL = SOURCE
;   CL = TARGET
;   AL = REFERENCE
; ==========================================

decode_relation:

    movzx edx, ax
    movzx ecx, ax

    shr edx, 6
    and edx, component_mask

    shr ecx, 3
    and ecx, component_mask

    and eax, component_mask

    ret

; ==========================================
; LOCAL RECOGNITION
;
; INPUT:
;   DIL = OBSERVER ID
;   SIL = OBSERVED ID
;
; OUTPUT:
;   AL = analytical result ID
;   DL = MSB/LSB presence mask
; ==========================================

recognize:

    cmp dil, component_mask
    ja .reserved

    cmp sil, component_mask
    ja .reserved

    movzx eax, dil
    lea rax, [rax + rax * 2]

    lea r8, [rel identities]
    add r8, rax

    cmp sil, [r8 + offset_self]
    je .self

    cmp sil, [r8 + offset_msb]
    je .msb

    cmp sil, [r8 + offset_lsb]
    je .lsb

.reserved:

    mov edx, neither
    jmp .resolve

.self:

    mov edx, msb_and_lsb
    jmp .resolve

.msb:

    mov edx, msb_only
    jmp .resolve

.lsb:

    mov edx, lsb_only

.resolve:

    lea r8, [rel equality_lut]
    movzx eax, byte [r8 + rdx]

    ret

; ==========================================
; OBSERVE COMPLETE RELATION
;
; INPUT:
;   DIL = OBSERVER ID
;   SI  = packed relation
;
; OUTPUT:
;   AL = SOURCE recognition
;   AH = TARGET recognition
;   DL = REFERENCE recognition
;
; Each component observes all three fields
; from its own local identity.
; ==========================================

observe_relation:

    push rbx
    push r12
    push r13
    push r14
    push r15

    movzx r12d, dil
    movzx r13d, si

    ; SOURCE

    mov esi, r13d
    shr esi, 6
    and esi, component_mask

    mov edi, r12d
    call recognize

    mov bl, al

    ; TARGET

    mov esi, r13d
    shr esi, 3
    and esi, component_mask

    mov edi, r12d
    call recognize

    mov r14b, al

    ; REFERENCE

    mov esi, r13d
    and esi, component_mask

    mov edi, r12d
    call recognize

    mov r15b, al

    ; RETURN ALL RESULTS

    movzx eax, bl
    movzx ecx, r14b
    shl ecx, 8
    or eax, ecx
    movzx edx, r15b

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx

    ret

; ==========================================
; CWD COMPARISON
;
; INPUT:
;   RDI = expected CWD string
;   RSI = observed CWD string
;
; OUTPUT:
;   EAX = 1 if identical
;   EAX = 0 if different
;
; Does not infer RESET from equality.
; ==========================================

compare_cwd:

.next:

    mov al, [rdi]
    cmp al, [rsi]
    jne .different

    test al, al
    jz .equal

    inc rdi
    inc rsi

    jmp .next

.equal:

    mov eax, 1
    ret

.different:

    xor eax, eax
    ret



; Strict MSB-only observation: previous component in cyclic ID order.
; EDI = observer ID, ESI = observed ID.
; EAX = result_pi or result_reserved; EDX = presence mask.
; No actual CWD or RESET verification is implied.

section .rodata
; RFC 1924 alphabet, custom fixed-width 3-digit integer encoding.
base85_alphabet: db '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz!#$%&()*+-;<=>?@^_`{|}~'
section .text
global base85_encode, base85_decode, base85_recognize
base85_recognize:
    sub rsp, 8
    call recognize
    add rsp, 8
    cmp edx, msb_only
    je .done
    mov eax, result_reserved
.done:
    ret

; EDI = 9-bit relation, RSI = writable buffer of 4 bytes.
; Encode tagged word (bit 15 set), most significant digit first.
; EAX = 3 on success, -1 on invalid input.
base85_encode:
    cmp edi, 0x1ff
    ja .invalid
    mov eax, edi
    or eax, 0x8000
    mov ecx, 85
    lea r8, [rel base85_alphabet]
    mov r9d, 2
.loop:
    xor edx, edx
    div ecx
    mov dl, [r8 + rdx]
    mov [rsi + r9], dl
    dec r9d
    jns .loop
    mov byte [rsi + 3], 0
    mov eax, 3
    ret
.invalid:
    mov eax, -1
    ret

; RDI = readable buffer of 3 bytes. EAX = 9-bit payload or -1.
base85_decode:
    lea r8, [rel base85_alphabet]
    xor eax, eax
    xor ecx, ecx
.next:
    mov dl, [rdi + rcx]
    xor r9d, r9d
.find:
    cmp dl, [r8 + r9]
    je .found
    inc r9d
    cmp r9d, 85
    jb .find
    jmp .invalid
.found:
    imul eax, eax, 85
    add eax, r9d
    inc ecx
    cmp ecx, 3
    jb .next
    mov edx, eax
    and edx, 0xfffffe00
    cmp edx, 0x8000
    jne .invalid
    and eax, 0x1ff
    ret
.invalid:
    mov eax, -1
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
