/* What there is of the C library: asm/memory.asm. */
#ifndef PASOGO_STRING_H
#define PASOGO_STRING_H

void *memcpy(void *to, const void *from, unsigned n);
void *memmove(void *to, const void *from, unsigned n);
void *memset(void *to, int c, unsigned n);
int memcmp(const void *a, const void *b, unsigned n);

#endif
