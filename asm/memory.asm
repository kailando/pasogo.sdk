; memcpy and its family. The compiler calls memcpy and memset by itself, to copy or clear a struct, so these follow
; its own convention (-mregparmcall): the arguments in AX, DX, CX, the result in AX.

	cpu	186
	bits	16
	global	memcpy, memmove, memset, memcmp

	section	.text

; void *memmove(void *to, const void *from, unsigned n)
memmove:
	cmp	ax, dx
	jbe	memcpy                  ; forwards is safe
	push	si
	push	di
	push	es
	push	ds
	pop	es
	mov	di, ax
	mov	si, dx
	add	di, cx
	add	si, cx
	dec	di
	dec	si
	std
	rep	movsb
	cld
	jmp	done

; void *memcpy(void *to, const void *from, unsigned n)
memcpy:
	push	si
	push	di
	push	es
	push	ds
	pop	es
	mov	di, ax
	mov	si, dx
	shr	cx, 1
	rep	movsw
	adc	cx, cx
	rep	movsb
done:
	pop	es
	pop	di
	pop	si
	ret

; void *memset(void *to, int c, unsigned n)
memset:
	push	si
	push	di
	push	es
	push	ds
	pop	es
	mov	di, ax
	mov	si, ax
	mov	al, dl
	mov	ah, dl
	shr	cx, 1
	rep	stosw
	adc	cx, cx
	rep	stosb
	mov	ax, si
	jmp	done

; int memcmp(const void *a, const void *b, unsigned n)
memcmp:
	push	si
	push	di
	push	es
	push	ds
	pop	es
	mov	si, ax
	mov	di, dx
	xor	ax, ax
	cmp	ax, ax                  ; for n = 0
	repe	cmpsb
	je	done
	sbb	ax, ax
	or	al, 1
	jmp	done
