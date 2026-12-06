export PATH := $(shell apio raw -- sh -c 'echo $$PATH')

BUILD := _build/default

# Simulates only the i2c controller, without compiling the rest of the project.
# I would use apio sim, but some modules aren't compiling right now.
.PHONY: sim-i2c
sim-i2c: $(BUILD)/savedata/i2c_controller_tb.out
	apio raw -- vvp $<

$(BUILD)/savedata/i2c_controller_tb.out: savedata/i2c_controller.sv savedata/i2c_controller_tb.sv savedata/i2c_target_model.svh
	@mkdir -p $(@D)
	apio raw -- iverilog -g2012 -I. -o $@ -DVCD_OUTPUT=$(BUILD)/savedata/i2c_controller_tb -DAPIO_SIM=1 savedata/i2c_controller.sv savedata/i2c_controller_tb.sv
