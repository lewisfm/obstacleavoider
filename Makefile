# Broken files that don't compile in iverilog, these are renamed to have a period at the start so
# apio doesn't pick them up.
BROKEN := game_state/game_state_tb.sv
BUILD := _build/default
SOURCES := $(shell find . -name '*.sv' -o -name '*.svh')
TOP := top
# These are iCE40 builtin modules that slang shouldn't try to handle itself.
SLANG_FLAGS := --blackboxed-module=SB_PLL40_CORE --blackboxed-module=SB_IO
# Declarations of the iCE40 builtin modules (Yosys's ice40/cells_sim.v), shared with the slang
# language server. It's checked in because Windows builds of Yosys don't ship yosys-config to find it.
ICE40_CELLS := .slang/lib/ice40_cells_sim.v


# Code snippet that sets $$h to the "hidden" version of broken filepath $$f.
HIDE = h="$$(dirname "$$f")/.$$(basename "$$f")"

# Runs `apio sim` on $(TB) with the broken files hidden, e.g. `make sim TB=savedata/save_load_tb.sv`
# GTKWave is run detached so the files are restored as soon as the simulation finishes.
sim:
	@test -n "$(TB)" || { echo "usage: make sim TB=path/to/module_tb.sv" >&2; exit 1; }
	@for f in $(BROKEN); do $(HIDE); \
		test ! -e "$$h" || { echo "error: $$h already exists, can't put broken file there" >&2; exit 1; }; \
	done
	@trap 'for f in $(BROKEN); do $(HIDE); test ! -e "$$h" || mv "$$h" "$$f"; done' EXIT INT TERM; \
	for f in $(BROKEN); do $(HIDE); mv "$$f" "$$h"; done; \
	apio sim --detach $(TB)

# Synthesizes the design to $(BUILD)/hardware.bin.
# This doesn't use apio build directly because that uses the Yosys builtin SystemVerilog frontend,
# which appears to be incredibly flawed (e.g. lots of syntax from SystemVerilog not supported, you
# can't have arrays of structs, you can't "return" things from functions, etc).
.PHONY: sim build upload clean
build: $(BUILD)/hardware.bin

# Builds and uploads the program.
upload: $(BUILD)/hardware.bin
	@apio raw -- iceprog $(BUILD)/hardware.bin

# Pack to bitstream
$(BUILD)/hardware.bin: $(BUILD)/hardware.asc
	@apio raw -- icepack $(BUILD)/hardware.asc $(BUILD)/hardware.bin
	@echo Bitstream: $@

# Place & route
$(BUILD)/hardware.asc: $(BUILD)/hardware.json constraints.pcf
	@apio raw -- nextpnr-ice40 -q --up5k --package sg48 --pcf constraints.pcf \
		--json $(BUILD)/hardware.json --asc $(BUILD)/hardware.asc

# Synthesize
$(BUILD)/hardware.json: $(SOURCES) sources.f $(ICE40_CELLS)
	@mkdir -p $(BUILD)
	@apio raw -- yosys -q -m slang -p "read_slang --keep-hierarchy -F sources.f --top=$(TOP) \
		--libfile=$(ICE40_CELLS) $(SLANG_FLAGS); \
		synth_ice40 -noflatten -top $(TOP) -json $(BUILD)/hardware.json"

clean:
	@rm -rf _build dump.vcd
