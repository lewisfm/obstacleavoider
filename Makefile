# Broken files that don't compile in iverilog, these are renamed to have a period at the start so
# apio doesn't pick them up.
BROKEN := game_state VGA_clock.sv VGA_renderer.sv VGA_sync.sv top.sv
BUILD := _build/default
SOURCES := $(shell find . -name '*.sv' -o -name '*.svh')
TOP := top
# These are iCE40 builtin modules that slang shouldn't try to handle itself.
SLANG_FLAGS := --blackboxed-module=SB_PLL40_CORE --blackboxed-module=SB_IO
YOSYS_DATA_DIR = $(shell apio raw -- yosys-config --datdir)


# Runs `apio sim` on $(TB) with the broken files hidden, e.g. `make sim TB=savedata/save_load_tb.sv`
# GTKWave is run detached so the files are restored as soon as the simulation finishes.
sim:
	@test -n "$(TB)" || { echo "usage: make sim TB=path/to/module_tb.sv" >&2; exit 1; }
	@for f in $(BROKEN); do \
		test ! -e ".$$f" || { echo "error: .$$f already exists, can't put broken file there" >&2; exit 1; }; \
	done
	@trap 'for f in $(BROKEN); do test ! -e ".$$f" || mv ".$$f" "$$f"; done' EXIT INT TERM; \
	for f in $(BROKEN); do mv "$$f" ".$$f"; done; \
	apio sim --detach $(TB)

# Synthesizes the design to $(BUILD)/hardware.bin.
# This doesn't use apio build directly because that uses the Yosys builtin SystemVerilog frontend,
# which appears to be incredibly flawed (e.g. most syntax newer than ~2005 not supported, you can't
# have arrays of structs, you can't return things from functions, etc).
.PHONY: sim build clean
build: $(BUILD)/hardware.bin

$(BUILD)/hardware.bin: $(BUILD)/hardware.asc
	apio raw -- icepack $(BUILD)/hardware.asc $(BUILD)/hardware.bin

$(BUILD)/hardware.asc: $(BUILD)/hardware.json constraints.pcf
	apio raw -- nextpnr-ice40 -q --up5k --package sg48 --pcf constraints.pcf \
		--json $(BUILD)/hardware.json --asc $(BUILD)/hardware.asc

$(BUILD)/hardware.json: $(SOURCES) sources.f
	@mkdir -p $(BUILD)
	apio raw -- yosys -q -m slang -p "read_slang -F sources.f --top=$(TOP) \
		--libfile=$(YOSYS_DATA_DIR)/ice40/cells_sim.v $(SLANG_FLAGS); \
		synth_ice40 -top $(TOP) -json $(BUILD)/hardware.json"

clean:
	rm -rf _build dump.vcd
