; The cartridge's battery-backed SRAM: 32 KB, on the low byte lane of PC Card A (byte n is at card address 2n).
; It is seen through the window at E0000, 8 KB of it at a time. For C: cdecl, see include/pasogo.h.

	cpu	186
	bits	16
	global	pg_sram_read, pg_sram_write

	section	.text

; void pg_sram_read(unsigned offset, void *to, unsigned n)
pg_sram_read:
	mov	cl, 0
	jmp	copy

; void pg_sram_write(unsigned offset, const void *from, unsigned n)
pg_sram_write:
	mov	cl, 1
copy:
	push	bp
	mov	bp, sp
	push	si
	push	di
	push	es
	push	0E000h
	pop	es
	mov	di, [bp+4]
	and	di, 7FFFh
	mov	dx, di
	shr	dx, 13
	or	dx, 0C000h              ; enabled, device 4, the 16 KB page
	call	map
	and	di, 1FFFh
	shl	di, 1
	mov	si, [bp+6]
	mov	bx, [bp+8]
.next:	or	bx, bx
	jz	.end
	test	di, 4000h               ; the next 8 KB
	jz	.here
	xor	di, di
	inc	dx
	and	dx, 0C003h
	call	map
.here:	or	cl, cl
	jz	.read
	mov	al, [si]
	mov	[es:di], al
	jmp	.done
.read:	mov	al, [es:di]
	mov	[si], al
.done:	inc	si
	inc	di
	inc	di
	dec	bx
	jmp	.next
.end:	xor	dx, dx                  ; and nothing there again
	call	map
	pop	es
	pop	di
	pop	si
	pop	bp
	ret

; DX to the window at E0000
map:
	mov	al, 0E0h
	out	6Ch, al
	mov	ax, dx
	out	6Eh, ax
	ret
