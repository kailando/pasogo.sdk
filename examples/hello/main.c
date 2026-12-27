/* A bit of everything: text, a picture that follows the pad, a beep on A, and how many times the cartridge has
   been started, kept in the SRAM. */
#include <pasogo.h>

static const unsigned char face[] = {       /* 16x16 */
	0x07, 0xE0, 0x18, 0x18, 0x20, 0x04, 0x40, 0x02, 0x44, 0x22, 0x8E, 0x71, 0x84, 0x21, 0x80, 0x01,
	0x80, 0x01, 0x90, 0x09, 0x88, 0x11, 0x46, 0x62, 0x41, 0x82, 0x20, 0x04, 0x18, 0x18, 0x07, 0xE0,
};

struct save { char mark[4]; unsigned long starts; };

static void number(int x, int y, unsigned long n)
{
	char s[11], *p = s + 10;

	*p = 0;
	do *--p = '0' + n % 10; while (n /= 10);
	pg_text(x, y, p, 1);
}

static unsigned long count_starts(void)
{
	static const char mark[4] = { 'H', 'E', 'L', 'O' };
	struct save s;
	int i, known = 1;

	pg_sram_read(0, &s, sizeof s);
	for (i = 0; i < 4; i++) {
		known &= s.mark[i] == mark[i];
		s.mark[i] = mark[i];
	}
	s.starts = known ? s.starts + 1 : 1;
	pg_sram_write(0, &s, sizeof s);
	return s.starts;
}

int main(void)
{
	int x = 152, y = 120;

	pg_fill(0, 0, PG_WIDTH, 2, 1);
	pg_fill(0, PG_HEIGHT - 2, PG_WIDTH, 2, 1);
	pg_text(70, 24, "Hello, PasoGo!", 2);
	pg_text(76, 206, "Pad: move   A: beep   Starts:", 1);
	number(256, 206, count_starts());

	for (;;) {
		unsigned pad = pg_held();
		int nx = x + !!(pad & PG_RIGHT) - !!(pad & PG_LEFT);
		int ny = y + !!(pad & PG_DOWN) - !!(pad & PG_UP);

		if (nx < 0 || nx > PG_WIDTH - 16) nx = x;
		if (ny < 48 || ny > 184) ny = y;
		if (nx != x || ny != y) pg_fill(x, y, 16, 16, 0);
		pg_blit(x = nx, y = ny, 2, 16, face);
		if (pg_pressed() & PG_A) pg_beep(5);
		pg_wait_tick();
	}
}
