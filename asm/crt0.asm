; The start of a PasoGo cartridge: no BIOS and no Koei code, the console runs this from its reset vector.
; It sets the machine up, copies the C program's data to RAM, starts the 60 Hz tick and calls main().
; From Brick Snake (github.com/vs-sr-dev/pasogo-emu, MIT). The hardware: docs/HARDWARE.md there.
;
; Memory: CS = F000, the 64 KB of ROM. DS = SS = 0050, the C program's 64 KB: its data from 0, the stack from
; the top down. The interrupt vectors are at 0000:0000, the screen at B800:0000.

	cpu	186
	bits	16

DATA_SEG equ	0050h                   ; also in pasogo.ld, which starts the data at offset 0 of it
TICKS	equ	19889                   ; 1.19333 MHz / 60 Hz

	extern	main, timer_input, timer_sound
	extern	data_rom, data_end, bss_start, bss_end  ; from pasogo.ld
	global	ticks

	section	.reset progbits alloc exec
	jmp	0F000h:start

	section	.start progbits alloc exec align=2

; VG230 registers (index, value): the values the console's own cartridges start it with
vg_table:
	db	0Ch,00h, 1Ah,00h, 1Bh,00h, 1Ch,00h, 1Dh,00h, 1Eh,00h, 1Fh,00h
	db	0C4h,7Fh
	db	01h,4Bh                 ; the CPU at CPUOSC / 4 = 8 MHz
	db	02h,00h, 03h,00h        ; no wait states
	db	04h,87h                 ; the RAM type, memory mapping on
	db	05h,21h, 06h,00h        ; the LCD fetches from the top 32 KB of RAM
	db	07h,00h, 08h,25h
	db	09h,01h                 ; keypad scan line 0
	db	0Dh,0ACh, 0Eh,0E6h, 10h,40h, 11h,0C0h, 13h,00h, 18h,00h
	db	20h,70h, 21h,3Ch, 23h,80h, 24h,00h, 25h,00h, 26h,00h, 27h,1Dh
	db	29h,80h, 2Ah,00h, 2Bh,00h, 2Ch,00h, 2Dh,0A0h, 2Eh,00h
	db	32h,0A3h, 33h,04h       ; GPIO 2 and 3 outputs; 3 is the buzzer
	db	38h,2Eh, 79h,00h
	db	0C2h,04h, 0C3h,0FFh, 0C5h,00h, 0C6h,0FFh, 0C7h,0FFh, 0C8h,0FFh, 0C9h,00h
	db	0CAh,0FFh, 0CCh,00h, 0C0h,00h, 0CDh,00h, 0CEh,00h, 0CFh,00h, 0D4h,10h
VG_N	equ	($ - vg_table) / 2

; the LCD controller: a 320x240 panel, its window at the buffer's start, no cursor
crtc_table:
	db	0C0h,00h, 0C1h,00h, 0CAh,25h, 0CBh,00h, 0CCh,00h, 0C2h,50h, 0CDh,00h
	db	0Ch,00h, 0Dh,00h, 0Ah,20h, 0Bh,00h, 0Eh,00h, 0Fh,00h
CRTC_N	equ	($ - crtc_table) / 2

start:
	cli
	cld
	xor	ax, ax
	out	0A0h, al                ; no NMI
	mov	al, 0C1h                ; reading C1 unlocks the power manager
	out	26h, al
	in	al, 27h
	mov	ax, cs
	mov	ds, ax

	; no RAM yet, so no stack
	mov	si, vg_table
	mov	cx, VG_N
.vg:	lodsw
	out	26h, ax
	loop	.vg

	mov	bx, 9020h               ; 80000-B7FFF: RAM, pages 20-2D
	mov	al, 80h
.map:	out	6Ch, al
	xchg	ax, bx
	out	6Eh, ax
	inc	ax
	xchg	ax, bx
	add	al, 4
	cmp	al, 0B8h
	jne	.map
	mov	al, 0C0h                ; C0000-EFFFF: nothing
.unmap:	out	6Ch, al
	xchg	ax, bx
	xor	ax, ax
	out	6Eh, ax
	xchg	ax, bx
	add	al, 4
	cmp	al, 0F0h
	jne	.unmap

	mov	si, crtc_table
	mov	cx, CRTC_N
	mov	dx, 3D4h
.crtc:	lodsw
	out	dx, ax
	loop	.crtc

	mov	al, 13h                 ; the 8259: one chip, vectors 08-0F
	out	20h, al
	mov	al, 08h
	out	21h, al
	mov	al, 09h
	out	21h, al
	mov	al, 0FFh
	out	21h, al

	mov	al, 56h                 ; DRAM refresh, as on a PC: timer 1 through DMA channel 0
	out	43h, al
	xor	al, al
	out	80h, al
	out	81h, al
	out	82h, al
	out	83h, al
	out	0Dh, al
	mov	al, 41h
	out	0Bh, al
	mov	al, 42h
	out	0Bh, al
	mov	al, 43h
	out	0Bh, al
	mov	al, 0FFh
	out	01h, al
	out	01h, al
	mov	al, 58h
	out	0Bh, al
	xor	al, al
	out	08h, al
	mov	al, 0Eh
	out	0Fh, al
	mov	al, 09h
	out	41h, al

	mov	al, 31h                 ; let the RAM settle: 200 x 256 counts of the time base, 43 ms
	out	26h, al
	mov	cx, 200
	in	al, 27h
	mov	ah, al
.settle: in	al, 27h
	cmp	al, ah
	je	.settle
	mov	ah, al
	loop	.settle

	mov	ax, DATA_SEG
	mov	ss, ax
	mov	sp, 0FFFEh
	mov	es, ax
	xor	di, di
	mov	si, data_rom            ; the initialised data, from the ROM
	mov	cx, data_end
	rep	movsb
	mov	di, bss_start           ; and the rest cleared
	mov	cx, bss_end
	sub	cx, di
	xor	al, al
	rep	stosb

	xor	ax, ax                  ; every vector to an IRET, the timer's to ours
	mov	es, ax
	xor	di, di
	mov	cx, 256
.vec:	mov	ax, nothing
	stosw
	mov	ax, cs
	stosw
	loop	.vec
	mov	word [es:8 * 4], timer

	mov	ax, 0B800h
	mov	es, ax
	xor	di, di
	xor	ax, ax
	mov	cx, 4000h
	rep	stosw
	mov	dx, 3DEh                ; the AT&T 640x400 mode, of which the panel shows a corner
	mov	al, 1
	out	dx, al
	mov	dx, 3D8h
	mov	al, 3Ah
	out	dx, al

	mov	al, 36h
	out	43h, al
	mov	al, TICKS & 0FFh
	out	40h, al
	mov	al, TICKS >> 8
	out	40h, al
	mov	al, 0FEh                ; the timer alone
	out	21h, al

	mov	ax, DATA_SEG
	mov	ds, ax
	mov	es, ax
	sti
	call	main
.stop:	hlt                             ; main() returned
	jmp	.stop

nothing:
	iret

; 60 times a second. It is the only user of ports 26 and 27 once main() runs.
timer:
	pusha
	push	ds
	mov	ax, DATA_SEG
	mov	ds, ax
	inc	word [ticks]
	call	timer_input
	call	timer_sound
	mov	al, 20h
	out	20h, al
	pop	ds
	popa
	iret

	section	.bss align=2
ticks	resw	1
