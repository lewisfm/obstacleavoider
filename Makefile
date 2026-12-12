# Broken files that don't compile in iverilog, these are renamed to have a period at the start so
# apio doesn't pick them up.
BROKEN := game_state VGA_clock.sv VGA_renderer.sv VGA_sync.sv top.sv

# Runs `apio sim` on $(TB) with the broken files hidden, e.g. `make sim TB=savedata/save_load_tb.sv`
# GTKWave is run detached so the files are restored as soon as the simulation finishes.
.PHONY: sim
sim:
	@test -n "$(TB)" || { echo "usage: make sim TB=path/to/module_tb.sv" >&2; exit 1; }
	@for f in $(BROKEN); do \
		test ! -e ".$$f" || { echo "error: .$$f already exists, can't put broken file there" >&2; exit 1; }; \
	done
	@trap 'for f in $(BROKEN); do test ! -e ".$$f" || mv ".$$f" "$$f"; done' EXIT INT TERM; \
	for f in $(BROKEN); do mv "$$f" ".$$f"; done; \
	apio sim --detach $(TB)
