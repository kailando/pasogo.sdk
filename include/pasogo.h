/* The PasoGo's hardware, for C. The functions are in asm/, one file a subject. */
#ifndef PASOGO_H
#define PASOGO_H

/* cdecl, whatever convention the C program itself is compiled with */
#define PG_API __attribute__((cdecl))

#define PG_WIDTH  320
#define PG_HEIGHT 240

/* ---- the screen: one bit a pixel, 1 is dark. Everything must stay inside it: nothing is clipped. */
PG_API void pg_clear(void);
PG_API void pg_fill(int x, int y, int w, int h, int dark);
PG_API void pg_blit(int x, int y, int wbytes, int h, const void *bits);  /* 8 pixels a byte, the top bit on the left */
PG_API void pg_text(int x, int y, const char *s, int size);              /* size 1-3; a character is 6x7 pixels, times size */

/* ---- the buttons */
enum { PG_A = 0x01, PG_B = 0x02, PG_UP = 0x04, PG_DOWN = 0x08, PG_RIGHT = 0x10, PG_LEFT = 0x20 };
PG_API unsigned pg_held(void);      /* down now */
PG_API unsigned pg_pressed(void);   /* gone down since the last call */

/* ---- the clock: 60 ticks a second */
#define PG_TICKS_PER_SECOND 60
PG_API unsigned pg_ticks(void);
PG_API void pg_wait_tick(void);     /* sleeps until the next one */

/* ---- the buzzer: one pitch only, the console's own. It returns at once and the sound goes on for that many ticks. */
PG_API void pg_beep(unsigned ticks);

/* ---- the battery-backed memory: 32 KB. A new one holds anything at all: keep a mark in it and check it. */
#define PG_SRAM_SIZE 0x8000u
PG_API void pg_sram_read(unsigned offset, void *to, unsigned n);
PG_API void pg_sram_write(unsigned offset, const void *from, unsigned n);

#endif
