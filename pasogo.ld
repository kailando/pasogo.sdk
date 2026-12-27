/* A 64 KB PasoGo cartridge. The ROM is F000:0000-FFFF: the code, then the initial values of the data, and the
   reset vector at FFF0. The data's own addresses are offsets in the RAM segment 0050 (see asm/crt0.asm). */
OUTPUT_FORMAT("elf32-i386")
OUTPUT_ARCH(i8086)
ENTRY(main)
SECTIONS
{
	.text 0 : { KEEP(*(.start)) *(.text .text.*) . = ALIGN(2); }
	data_rom = SIZEOF(.text);

	.data 0 : AT(data_rom)
	{
		SHORT(0)                /* so that nothing is at the address NULL */
		*(.data .data.* .rodata .rodata.*)
		. = ALIGN(2);
		data_end = .;
	}
	.bss data_end (NOLOAD) : { bss_start = .; *(.bss .bss.* COMMON) . = ALIGN(2); bss_end = .; }

	.reset 0xFFF0 : AT(0xFFF0) { KEEP(*(.reset)) }

	/DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) }

	ASSERT(data_rom + SIZEOF(.data) <= 0xFFF0, "the program does not fit in the 64 KB ROM")
	ASSERT(bss_end <= 0xF000, "too many variables: 4 KB must be left for the stack")
}
