IVERILOG ?= iverilog
PYTHON ?= python3
RTL := $(wildcard src/*.sv)
TESTS := alu control registers memory cpu_pipeline
.PHONY: test snake visualize clean play $(TESTS)

test: $(TESTS)

$(TESTS): %: build/%_tb
	vvp $<
	@echo "PASS $@"

build/%_tb: testbenches/%_tb.sv $(RTL) | build
	$(IVERILOG) -g2012 -s $*_tb -o $@ $(RTL) $<

build:
	mkdir -p $@

snake: build/snake_tb snake/snake_imem.hex
	vvp $< > build/frames.txt
	$(PYTHON) demo/check_frames.py build/frames.txt

visualize: build/snake_tb snake/snake_imem.hex
	$(PYTHON) demo/visualize_game.py

play:
	$(PYTHON) demo/play_snake.py

clean:
	rm -rf build

CROSS ?= riscv64-unknown-elf-
.PHONY: firmware gif
firmware: | build
	$(CROSS)gcc -march=rv32i -mabi=ilp32 -O1 -ffreestanding -fno-delete-null-pointer-checks -fwrapv -msmall-data-limit=0 -nostdlib -T snake/link.ld snake/start.S snake/snake.c -lgcc -o build/snake.elf
	$(CROSS)objcopy -O binary -j .text build/snake.elf build/snake_text.bin
	cd build && $(PYTHON) ../snake/bin2hex.py

gif: snake
	$(PYTHON) demo/export_gif.py
