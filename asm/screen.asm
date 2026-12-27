; Drawing on the 320x240 screen, one bit a pixel (1 is dark). The buffer is at B800:0000, 80 bytes a line of
; which the panel shows 40, in four banks of 8 KB: line y is in bank y & 3. For C: cdecl, see include/pasogo.h.

	cpu	186
	bits	16
	global	pg_clear, pg_fill, pg_blit, pg_text

%macro	ENTER_C 0                       ; arguments from [bp+4]; what cdecl wants kept, kept
	push	bp
	mov	bp, sp
	push	si
	push	di
	push	es
	push	0B800h
	pop	es
	cld
%endmacro
%macro	LEAVE_C 0
	pop	es
	pop	di
	pop	si
	pop	bp
	ret
%endmacro

	section	.text

; void pg_clear(void)
pg_clear:
	ENTER_C
	xor	di, di
	xor	ax, ax
	mov	cx, 4000h
	rep	stosw
	LEAVE_C

; one row of up to 16 pixels at [rx], [ry]: AX the pixels, DX which of them, from bit 15
row:
	pusha
	mov	di, [ry]
	mov	si, di
	and	si, 3
	shl	si, 13
	shr	di, 2
	imul	di, di, 80
	add	di, si
	mov	cx, [rx]
	mov	si, cx
	shr	si, 3
	add	di, si
	xor	bx, bx
	and	cx, 7
	jz	.put
.shift:	shr	ax, 1
	rcr	bl, 1
	shr	dx, 1
	rcr	bh, 1
	loop	.shift
.put:	not	dx
	not	bh
	xchg	al, ah
	xchg	dl, dh
	and	[es:di], dx
	or	[es:di], ax
	and	[es:di+2], bh
	or	[es:di+2], bl
	popa
	ret

; void pg_fill(int x, int y, int w, int h, int dark)
pg_fill:
	ENTER_C
	cmp	word [bp+8], 0
	jle	.end
	cmp	word [bp+10], 0
	jle	.end
	xor	si, si
	cmp	word [bp+12], 0
	je	.light
	dec	si
.light:	mov	ax, [bp+6]
	mov	[ry], ax
.line:	mov	ax, [bp+4]
	mov	[rx], ax
	mov	cx, [bp+8]
.part:	mov	dx, 0FFFFh
	cmp	cx, 16
	jae	.wide
	shr	dx, cl
	not	dx
.wide:	mov	ax, si
	and	ax, dx
	call	row
	add	word [rx], 16
	sub	cx, 16
	jg	.part
	inc	word [ry]
	dec	word [bp+10]
	jnz	.line
.end:	LEAVE_C

; void pg_blit(int x, int y, int wbytes, int h, const void *bits)
pg_blit:
	ENTER_C
	cmp	word [bp+8], 0
	jle	.end
	cmp	word [bp+10], 0
	jle	.end
	mov	si, [bp+12]
	mov	ax, [bp+6]
	mov	[ry], ax
.line:	mov	ax, [bp+4]
	mov	[rx], ax
	mov	cx, [bp+8]
.byte:	xor	ax, ax
	mov	ah, [si]
	inc	si
	mov	dx, 0FF00h
	call	row
	add	word [rx], 8
	loop	.byte
	inc	word [ry]
	dec	word [bp+10]
	jnz	.line
.end:	LEAVE_C

; void pg_text(int x, int y, const char *s, int size)
pg_text:
	ENTER_C
	mov	ax, [bp+4]
	mov	[tx], ax
	mov	ax, [bp+10]
	cmp	ax, 1                   ; one to three times
	jge	.low
	mov	al, 1
.low:	cmp	ax, 3
	jle	.high
	mov	al, 3
.high:	xor	ah, ah
	mov	[size], ax
	mov	si, [bp+8]
.next:	lodsb
	or	al, al
	jz	.end
	cmp	al, 'a'                 ; there are no small letters
	jb	.big
	cmp	al, 'z'
	ja	.big
	sub	al, 20h
.big:	sub	al, ' '
	cmp	al, FONT_N
	jb	.known
	xor	al, al
.known:	call	glyph
	mov	al, 6
	mul	byte [size]
	add	[tx], ax
	jmp	.next
.end:	LEAVE_C

; the character AL (from 0) at [tx], [bp+6]
glyph:
	push	si
	xor	ah, ah
	imul	ax, ax, 7
	add	ax, font
	mov	si, ax
	mov	ax, [tx]
	mov	[rx], ax
	mov	ax, [bp+6]
	mov	[ry], ax
	mov	al, 6                   ; the mask: six columns, enlarged
	mul	byte [size]
	mov	dx, 0FFFFh
	cmp	al, 16
	jae	.lines
	mov	cl, al
	shr	dx, cl
	not	dx
.lines:	mov	cx, 7
.line:	push	cx
	cs lodsb
	mov	ah, al
	shl	ah, 3
	xor	bx, bx
	mov	ch, 5
.bit:	shl	ah, 1
	sbb	al, al
	mov	cl, [size]
.copy:	shl	al, 1
	rcl	bx, 1
	dec	cl
	jnz	.copy
	dec	ch
	jnz	.bit
	mov	al, 5
	mul	byte [size]
	mov	cl, 16
	sub	cl, al
	shl	bx, cl
	mov	ax, bx
	mov	cx, [size]
.same:	call	row
	cmp	byte [size], 3          ; 18 pixels wide: the last two are the gap
	jne	.down
	pusha
	add	word [rx], 16
	xor	ax, ax
	mov	dx, 0C000h
	call	row
	sub	word [rx], 16
	popa
.down:	inc	word [ry]
	loop	.same
	pop	cx
	loop	.line
	pop	si
	ret

%include "font.inc"

	section	.bss align=2
rx	resw	1                       ; where "row" draws
ry	resw	1
tx	resw	1
size	resw	1
