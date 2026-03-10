# Pipelined RISC-V processor build and simulation
# Requires Icarus Verilog (iverilog, vvp), Python 3 and optionally GTKWave

PROG   ?= default
BUILD  := build
RTL    := $(shell find rtl -name '*.v')

.PHONY: all run verbose fib wave clean FORCE

all: run

# always re-assemble so switching PROG takes effect
$(BUILD)/instructions.txt: FORCE
	@mkdir -p $(BUILD)
	python3 scripts/assembler.py programs/$(PROG).s $(BUILD)

$(BUILD)/sim: tb/pipe_tb.v $(RTL)
	@mkdir -p $(BUILD)
	iverilog -g2005 -I rtl -o $@ tb/pipe_tb.v

$(BUILD)/sim_verbose: tb/pipe_tb_prints.v $(RTL) $(BUILD)/instructions.txt
	@mkdir -p $(BUILD)
	iverilog -g2005 -I rtl -I $(BUILD) -o $@ tb/pipe_tb_prints.v

# Quiet run, writes register_file.txt, data_mem.txt and wave.vcd into build/
run: $(BUILD)/sim $(BUILD)/instructions.txt
	cd $(BUILD) && vvp sim

# Cycle by cycle trace of every pipeline stage
verbose: $(BUILD)/sim_verbose
	cd $(BUILD) && vvp sim_verbose

# Run the Fibonacci program
fib:
	$(MAKE) run PROG=fibonacci

wave: run
	gtkwave $(BUILD)/wave.vcd tb/wave.gtkw

clean:
	rm -rf $(BUILD)
