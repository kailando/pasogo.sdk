# Builds one cartridge. An example's Makefile sets NAME (and SRCS, if it is not only main.c) and includes this.

SDK   := $(dir $(lastword $(MAKEFILE_LIST)))
CROSS ?= ia16-elf-
NASM  ?= nasm
EMU   ?= pasogo-emu
SRCS  ?= main.c

# The CPU is a NEC V30. Not -march=v30mz, the WonderSwan's: that one uses AAD with bases other than 10, which a V30
# takes as 10, and the results are silently wrong. -mregparmcall is for the program's own functions and libgcc's
# (its 32-bit divisions): the Wonderful toolchain has no libgcc without it.
ARCH    := -march=v30 -mcmodel=small -mregparmcall
CFLAGS  ?= -O2 -Wall
CFLAGS  += $(ARCH) -std=gnu99 -ffreestanding -ffunction-sections -fdata-sections -I$(SDK)include
LDFLAGS += $(ARCH) -nostdlib -nostartfiles -T $(SDK)pasogo.ld -Wl,--no-check-sections,--gc-sections

# The Wonderful toolchain keeps its libgcc where gcc does not look for it (elsewhere this folder is just not there).
# It is the V30MZ's, but has no AAD in it.
LDFLAGS += -L$(dir $(shell $(CROSS)gcc -print-prog-name=ld))../../lib/v30mz/small

ASM  := crt0 input memory screen sound sram
OBJS := $(ASM:%=build/%.o) $(SRCS:%.c=build/%.o)

$(NAME).ic4: build/$(NAME).elf
	$(CROSS)objcopy -O binary --gap-fill=0xff --pad-to=0x10000 $< $@

build/$(NAME).elf: $(OBJS) $(SDK)pasogo.ld
	$(CROSS)gcc $(LDFLAGS) -o $@ $(OBJS) -lgcc

build/%.o: $(SDK)asm/%.asm $(SDK)asm/font.inc | build
	$(NASM) -f elf32 -I$(SDK)asm/ -o $@ $<

build/%.o: %.c $(SDK)include/pasogo.h | build
	$(CROSS)gcc $(CFLAGS) -c -o $@ $<

build:
	mkdir -p build

run: $(NAME).ic4
	$(EMU) $<

clean:
	rm -rf build $(NAME).ic4

.PHONY: run clean
