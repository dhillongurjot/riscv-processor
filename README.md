# Pipelined RISC-V Processor

[![RTL Simulation](https://github.com/dhillongurjot/riscv-processor/actions/workflows/simulation.yml/badge.svg)](https://github.com/dhillongurjot/riscv-processor/actions/workflows/simulation.yml)

A five-stage, 32-bit RISC-V core in SystemVerilog. The processor runs a compiled C program that draws Snake by writing two-bit colour values to a memory-mapped framebuffer.

![Snake moving across the simulated framebuffer and wrapping at the right edge](docs/snake.gif)

*32 snapshots from RTL simulation, played back at reduced speed. The testbench reads the game’s 32 × 16 tile region directly from framebuffer memory.*

## Run the simulation

Install GNU Make, Icarus Verilog and Python 3. On macOS with Homebrew, run `brew install icarus-verilog` if you already have Make and Python.

From the repository root:

```sh
make test
make snake
```

The first command runs five self-checking testbenches. The second loads the [bundled instruction image](snake/snake_imem.hex), writes snapshots to `build/frames.txt` and checks that the snake moves. No cross-compiler is required for either command.

```text
stalls=1 x3=30 x4=30 x5=31
PASS cpu_pipeline
PASS Snake: 32 captures, 32 distinct grids
```

Icarus may warn that the image is shorter than instruction memory. The program occupies 216 of the 2,048 available words.

For interactive viewing, install Pygame in a Python environment and run `make visualize`. Space pauses playback and the arrow keys step through snapshots while paused. `make play` launches a separate Python game with keyboard input.

## Architecture

![Pipeline with writeback, operand forwarding, a load-use interlock and VGA output](docs/architecture.svg)

[system.sv](src/system.sv) connects the [pipelined core](src/cpu_pipeline.sv), [framebuffer](src/framebuffer.sv) and [VGA controller](src/vga_controller.sv). The core has separate 8 KiB instruction and data memories.

| Stage | Work performed |
| --- | --- |
| IF | Fetch a 32-bit instruction using the program counter. |
| ID | Read registers, decode the instruction and resolve direct jumps. |
| EX | Select forwarded operands, execute the ALU operation and resolve branches and indirect jumps. |
| MEM | Read or write a word in data memory. Stores below 0x0C00 also update the display. |
| WB | Write the memory or execution result to the destination register. |

The core implements an RV32I subset. It supports integer arithmetic, shifts, comparisons, conditional branches, jumps, upper immediates and word loads and stores. Byte and halfword accesses, fences and system instructions are outside the implemented subset.

## Following a dependency through the pipeline

The [pipeline test](testbenches/cpu_pipeline_tb.sv) starts with 10 in x1 and 20 in x2, then executes this sequence:

```asm
add  x3, x1, x2     # 30
sw   x3, 0(x0)      # store the result before x3 reaches writeback
lw   x4, 0(x0)      # read back 30
addi x5, x4, 1      # 31 after one stall
```

The store needs two different values. The ALU uses the immediate to calculate the address, while the data port needs the preceding addition’s result. Routing the register file value directly to the data port caused this test to store zero. The store now takes its data from the forwarded second operand.

The load creates a different dependency. Its result becomes available after the memory access, so the interlock holds the PC and IF/ID register for one cycle and inserts a bubble into EX.

![Cycle samples from the pipeline test showing the PC hold and writeback forwarding](docs/load-use.svg)

*Values sampled after each rising edge in [the pipeline test](testbenches/cpu_pipeline_tb.sv). At C8, forwardA = 01 selects the writeback value. Run `make cpu_pipeline` to regenerate `build/cpu_pipeline.vcd`.*

## Display interface

The VGA controller scans 640 × 480 visible pixels at a 25 MHz pixel clock, with 800 clocks per line and 525 lines per frame (59.52 Hz). Each 20 × 20 pixel tile stores two bits, so the entire 32 × 24 display uses 1,536 bits of tile storage.

For tile coordinates `(x, y)`, the CPU writes to byte address `4 × (32 × y + x)`. The low two bits select black (0), green (1), red (2) or yellow (3). The [C program](snake/snake.c) uses rows 0–15. The remaining eight rows are available to software.

## Verification and scope

The [testbenches](testbenches/) cover ALU operations, selected decoder outputs, register reads and writes, word memory accesses and pipeline dependencies. The [system test](testbenches/snake_tb.sv) waits 20,000 cycles and samples the first 512 tiles every 12,000 cycles. [The checker](demo/check_frames.py) validates capture order, tile codes, a single head per snapshot and movement across snapshots.

These checks exercise the CPU-to-framebuffer path. VGA sync timing, full ISA compliance and FPGA operation remain unverified. The earlier [single-cycle core](src/cpu.sv) is retained for reference and is outside the regression suite.

See [development notes](docs/development.md) for the firmware build, assembler and additional commands.
