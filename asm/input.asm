; The buttons and the clock. For C: cdecl, see include/pasogo.h.

	cpu	186
	bits	16
	extern	ticks
	global	timer_input, pg_held, pg_pressed, pg_ticks, pg_wait_tick

	section	.text

; from the timer interrupt, DS set: AX and BX free
timer_input:
	mov	ax, 0109h               ; keypad scan line 0
	out	26h, ax
	mov	al, 0Ah
	out	26h, al
	in	al, 27h
	not	al
	and	al, 3Fh
	mov	ah, [held]
	mov	[held], al
	not	ah
	and	ah, al
	or	[pressed], ah
	ret

; unsigned pg_held(void)
pg_held:
	mov	al, [held]
	xor	ah, ah
	ret

; unsigned pg_pressed(void)
pg_pressed:
	xor	ax, ax
	xchg	al, [pressed]
	ret

; unsigned pg_ticks(void)
pg_ticks:
	mov	ax, [ticks]
	ret

; void pg_wait_tick(void)
pg_wait_tick:
	mov	ax, [ticks]
.w:	hlt
	cmp	ax, [ticks]
	je	.w
	ret

	section	.bss
held	resb	1
pressed	resb	1                       ; since pg_pressed() last asked
