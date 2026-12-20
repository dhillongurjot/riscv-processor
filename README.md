# Pipelined RISC-V Processor

[![RTL Simulation](https://github.com/dhillongurjot/riscv-processor/actions/workflows/simulation.yml/badge.svg)](https://github.com/dhillongurjot/riscv-processor/actions/workflows/simulation.yml)

A five-stage, 32-bit RISC-V processor implemented in SystemVerilog. The design integrates operand forwarding, hazard detection, separate instruction and data memories, and a memory-mapped VGA framebuffer.

A Snake game written in C runs on the processor in RTL simulation, updating the display through memory-mapped store instructions.

![Snake RTL simulation](docs/snake.gif)

*Framebuffer output captured from 32 snapshots of the RTL simulation, played back at reduced speed.*

## Architecture

![Processor architecture](docs/architecture.svg)

The [top-level system](src/system.sv) connects the [pipelined processor](src/cpu_pipeline.sv), [framebuffer](src/framebuffer.sv) and [VGA controller](src/vga_controller.sv).

| Parameter | Specification |
| --- | --- |
| Instruction set | RV32I subset |
| Datapath width | 32 bits |
| Pipeline depth | 5 stages |
| Register file | 32 × 32 bits |
| Instruction memory | 8 KiB |
| Data memory | 8 KiB |
| Display resolution | 640 × 480 |
| Framebuffer | 32 × 24 tiles, 2 bits per tile |
| Simulation | Icarus Verilog |

### Pipeline stages

| Stage | Operation |
| --- | --- |
| IF | Fetch the instruction at the current program counter. |
| ID | Decode the instruction, read source registers and resolve direct jumps. |
| EX | Select forwarded operands, execute ALU operations and resolve branches and indirect jumps. |
| MEM | Access data memory and the memory-mapped framebuffer. |
| WB | Write the memory or execution result to the destination register. |

The processor supports integer arithmetic, logical operations, shifts, comparisons, conditional branches, jumps, upper immediates and word loads and stores.

Byte and halfword memory accesses, fences and system instructions are outside the implemented RV32I subset.

## Hazard Handling

### Operand forwarding

The [forwarding unit](src/forwarding_unit.sv) resolves read-after-write dependencies by selecting results from the EX/MEM and MEM/WB pipeline registers. EX/MEM takes priority when both stages contain a matching destination register.

A writeback bypass also handles instructions that read a register during the same clock cycle in which it is updated.

### Store forwarding and load-use hazards

The following instruction sequence is exercised by the [pipeline testbench](testbenches/cpu_pipeline_tb.sv), with `x1 = 10` and `x2 = 20`.

```asm
add  x3, x1, x2     # x3 = 30
sw   x3, 0(x0)      # Store the forwarded result
lw   x4, 0(x0)      # Load 30 from memory
addi x5, x4, 1      # x5 = 31 after one stall
```

The store instruction requires two independent operands. The ALU uses the immediate to calculate the memory address, while the memory write port requires the result of the preceding addition.

During testing, the store initially wrote zero because its data input was connected directly to the register file output. Routing the forwarded second operand to the memory write path corrected the dependency.

The subsequent load introduces a load-use hazard. Since the loaded value becomes available after the memory stage, the hazard detection logic holds the program counter and IF/ID register for one cycle and inserts a bubble into EX.

![Load-use hazard timing diagram](docs/load-use.svg)

*Pipeline signals sampled after each rising clock edge. At cycle 8, `forwardA = 01` selects the writeback value.*

| Register | Expected | Observed |
| --- | ---: | ---: |
| x3 | 30 | 30 |
| x4 | 30 | 30 |
| x5 | 31 | 31 |

The sequence completes with one load-use stall.

## VGA Display and Framebuffer

The [VGA controller](src/vga_controller.sv) generates horizontal and vertical synchronization signals using a 25 MHz pixel clock.

| Parameter | Value |
| --- | --- |
| Visible resolution | 640 × 480 |
| Horizontal period | 800 pixel clocks |
| Vertical period | 525 lines |
| Refresh rate | 59.52 Hz |
| Tile dimensions | 20 × 20 pixels |
| Framebuffer dimensions | 32 × 24 tiles |
| Total tile storage | 1,536 bits |
| Memory-mapped address range | 0x0000–0x0BFF |

Each framebuffer entry stores a two-bit colour value. The processor updates individual tiles using word-aligned store instructions.

For a tile at coordinates `(x, y)`, the corresponding byte address is:

```text
address = 4 × (32 × y + x)
```

| Encoding | Colour | Game state |
| --- | --- | --- |
| `00` | Black | Empty |
| `01` | Green | Snake body |
| `10` | Red | Food |
| `11` | Yellow | Snake head |

The [Snake application](snake/snake.c) uses the first 16 rows of the 24-row framebuffer, leaving the remaining eight rows available to software.

## Software Toolchain

The Snake application is written in C and compiled for the RV32I architecture using the RISC-V GCC cross-compiler.

The firmware build combines the C source, startup assembly and linker script into an ELF executable. The instruction section is extracted and converted into a hexadecimal memory image for initialization through `$readmemh`.

| File | Purpose |
| --- | --- |
| [snake.c](snake/snake.c) | Game logic and framebuffer writes |
| [start.S](snake/start.S) | Stack initialization and program entry |
| [link.ld](snake/link.ld) | Instruction and data memory layout |
| [assembler.py](snake/assembler.py) | Custom two-pass RISC-V assembler |
| [bin2hex.py](snake/bin2hex.py) | Binary-to-hexadecimal conversion |
| [snake_imem.hex](snake/snake_imem.hex) | Precompiled instruction memory image |

The custom Python assembler resolves labels during the first pass and encodes supported instructions during the second pass.

## Verification

The design is tested through module-level testbenches and an integrated processor simulation using Icarus Verilog.

| Testbench | Verification scope | Result |
| --- | --- | --- |
| [alu_tb.sv](testbenches/alu_tb.sv) | Arithmetic, logical operations, shifts and comparisons | Pass |
| [control_tb.sv](testbenches/control_tb.sv) | Instruction decoding and control signals | Pass |
| [registers_tb.sv](testbenches/registers_tb.sv) | Register reads, writes and zero-register behaviour | Pass |
| [memory_tb.sv](testbenches/memory_tb.sv) | Word-level memory reads and writes | Pass |
| [cpu_pipeline_tb.sv](testbenches/cpu_pipeline_tb.sv) | Forwarding, pipeline stalls and register dependencies | Pass |
| [snake_tb.sv](testbenches/snake_tb.sv) | Program execution and framebuffer updates | Pass |

### System-level simulation

The integrated testbench allows 20,000 clock cycles for initialization before capturing 32 framebuffer snapshots at intervals of 12,000 cycles.

The [frame checker](demo/check_frames.py) validates snapshot order, tile encodings, snake head count and movement between snapshots.

```text
stalls=1 x3=30 x4=30 x5=31
PASS cpu_pipeline
PASS Snake: 32 captures, 32 distinct grids
```

GitHub Actions automatically runs the regression tests on every push and pull request.

The simulation covers the processor-to-framebuffer data path. VGA synchronization timing, full RV32I compliance and physical FPGA operation remain unverified.

## Repository Structure

```text
riscv-processor/
├── src/                 SystemVerilog RTL
├── testbenches/         Module and system-level testbenches
├── snake/               C source, assembler and firmware
├── demo/                Framebuffer visualization and validation
├── docs/                Architecture diagrams and development notes
├── .github/workflows/   Automated simulation workflow
├── Makefile             Build and simulation targets
└── README.md
```

The original [single-cycle processor](src/cpu.sv) is retained for reference. The five-stage pipelined implementation is used by the integrated system.

## Running the Simulation

### Requirements

- GNU Make
- Icarus Verilog
- Python 3
- Pygame (optional, for visualization)

On macOS, install Icarus Verilog using Homebrew:

```sh
brew install icarus-verilog
```

### Clone the repository

```sh
git clone https://github.com/dhillongurjot/riscv-processor.git
cd riscv-processor
```

### Run the testbenches

```sh
make test
```

### Run the Snake simulation

```sh
make snake
```

The simulation loads the bundled instruction memory image and saves framebuffer snapshots to `build/frames.txt`. A RISC-V cross-compiler is not required to run the existing simulation.

Icarus Verilog may report that the instruction image is shorter than the allocated memory. The bundled program occupies 216 of the 2,048 available instruction words.

### Visualize the simulation

Install Pygame in a Python environment:

```sh
python3 -m pip install pygame
```

Launch the framebuffer visualizer:

```sh
make visualize
```

| Key | Action |
| --- | --- |
| Space | Pause or resume playback |
| Left arrow | Previous frame while paused |
| Right arrow | Next frame while paused |
| Escape | Exit |

### Additional commands

| Command | Function |
| --- | --- |
| `make test` | Run all five module and pipeline testbenches |
| `make cpu_pipeline` | Run the pipeline test and generate a VCD waveform |
| `make snake` | Execute the integrated Snake simulation |
| `make visualize` | Replay simulated framebuffer output |
| `make play` | Launch the standalone Python implementation |
| `make gif` | Generate the simulation GIF using Pillow |
| `make firmware` | Build an experimental firmware image |
| `make clean` | Remove generated build files |

See the [development notes](docs/development.md) for firmware build instructions, toolchain requirements and additional implementation details.
