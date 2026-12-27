# pasogo.sdk
A software development kit for the Koei Pasogo, helped by vs-sr-dev

Write a cartridge in C, on top of a small library in assembly. The console has no BIOS of its own and nothing here
is Koei's: what you build can be shared.

**So far it has only been run in [pasogo-emu](https://github.com/vs-sr-dev/pasogo-emu), never on a real console.**

## Building

You need [NASM](https://www.nasm.us/), GNU make and gcc-ia16 (`ia16-elf-gcc`):

- Ubuntu: `gcc-ia16-elf`, from the PPA `ppa:tkchia/build-ia16`
- other systems: the [source](https://gitlab.com/tkchia/build-ia16), or `toolchain-gcc-ia16-elf` in the
  [Wonderful toolchain](https://wonderful.asie.pl/) (Linux and Windows), with its `bin` folder in the `PATH`

```
cd examples/hello
make            # hello.ic4, a 64 KB cartridge
make run        # opens it in pasogo-emu (or: make run EMU=/path/to/pasogo-emu)
```

For a cartridge of your own, copy `examples/hello` and change `NAME` in its `Makefile` (and `SRCS`, if it is more
than `main.c`).

## What there is

| | |
|---|---|
| `include/pasogo.h` | the functions: screen, text, buttons, 60 Hz clock, buzzer, SRAM |
| `asm/` | the same in NASM, one file a subject; `crt0.asm` starts the console and calls `main()` |
| `pasogo.ld` | the memory map: 64 KB of ROM, 64 KB for data and stack |
| `pasogo.mk` | the build rules the examples include |
| `examples/` | `hello`: text, a picture that follows the pad, a beep, a counter in the SRAM |

Functions written in assembly are cdecl: arguments on the stack, the caller removes them; keep `SI`, `DI`, `BP`,
`DS` and `ES`. In C, declare them with `PG_API`.

Two things to know:

- Compile for the V30 (`-march=v30`), not for the WonderSwan's V30MZ: the two do not run `AAD` alike, and a program
  built for the second gives wrong results without a warning. `pasogo.mk` takes care of it.
- There is no C library: only `memcpy`, `memmove`, `memset` and `memcmp` (`include/string.h`), which the compiler
  itself needs.

The startup code and the drawing come from [Brick Snake](https://github.com/vs-sr-dev/pasogo-emu/tree/main/homebrew/snake)
(MIT). The hardware is described in pasogo-emu's
[docs/HARDWARE.md](https://github.com/vs-sr-dev/pasogo-emu/blob/main/docs/HARDWARE.md).
