# Development notes

Run Make from the repository root. All simulation output goes into `build/`.

| Command | Result |
| --- | --- |
| `make test` | ALU, decoder, register file, memory and pipeline checks |
| `make cpu_pipeline` | Pipeline test and VCD trace |
| `make snake` | Run the integrated system and check captured grids |
| `make gif` | Regenerate the README animation with Pillow 9.1 or later |
| `make visualize` | Run the simulation and replay the grids in Pygame |
| `make play` | Start the standalone Pygame implementation |
| `make clean` | Remove generated build files |

## Firmware

The default simulation uses the checked-in hex image. The optional `make firmware` target builds a separate candidate in `build/snake_imem.hex` using a bare-metal GCC toolchain with RV32I/ILP32 multilib support. Set `CROSS` to change the default `riscv64-unknown-elf-` prefix.

The target links start.S and snake.c, extracts the text section and converts little-endian words to hexadecimal. This recipe is experimental. The original compiler flags were not recorded. The loader initializes instruction memory only, so initialized data such as the random seed may differ from the C source. Compare memory initialization and simulation results before replacing the bundled image.

The Python assembler in `snake/assembler.py` is a separate tool for small assembly programs. Its two passes collect labels and encode instructions as binary text. GCC handles startup assembly for the C build.

## Pipeline regression

The directed test checks both operands of an addition, an immediately dependent store, a load followed by a dependent ADDI, a negative immediate and an overlapping writeback and decode. The timing figure uses decimal data values with signed display for −1. Cycle 1 starts at the first rising edge after reset release.

Changes to the original core:

- Select forwarded operand B for store data, keeping the address immediate on the ALU path.
- Bypass a matching writeback value to either decode operand, excluding x0.
- Select subtraction only for the register form of ADD/SUB. Bit 30 is part of the immediate for ADDI.
- Parameterize the instruction image so the directed test can supply its own program without a time-zero race.

The system test uses a shorter capture window than the original 80-snapshot run. Its default 32 samples span 404,000 post-reset clocks including warm-up. Snapshot intervals are independent of software updates. The checker assumes one head at each sample, so changes to the firmware or timing can require different sampling points.
