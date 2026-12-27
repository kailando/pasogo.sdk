; The buzzer: on or off. Its pitch is the console's own, about 3781 Hz. For C: cdecl, see include/pasogo.h.

	cpu	186
	bits	16
	global	timer_sound, pg_beep

	section	.text

; from the timer interrupt, DS set: AX free
timer_sound:
	cmp	word [left], 0
	je	.done
	dec	word [left]
	mov	ax, 0C33h               ; GPIO 3 on; 2 stays as the console's cartridges leave it
	jnz	.set
	mov	ah, 04h
.set:	out	26h, ax
.done:	ret

; void pg_beep(unsigned ticks)
pg_beep:
	push	bp
	mov	bp, sp
	mov	ax, [bp+4]
	inc	ax                      ; the tick that turns it off
	mov	[left], ax
	pop	bp
	ret

	section	.bss align=2
left	resw	1
