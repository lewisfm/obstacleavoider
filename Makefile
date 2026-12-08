BUILD := _build/default
I2C_BUILD := $(BUILD)/savedata

# Simulates only the i2c controller, without compiling the rest of the project.
# I would use apio sim, but some modules aren't compiling right now.
# vvp is run inside the build dir so the testbench's dump.vcd is saved there.
.PHONY: sim-i2c
sim-i2c: $(I2C_BUILD)/i2c_controller_tb.out
	cd $(I2C_BUILD) && apio raw -- vvp i2c_controller_tb.out

# Runs the i2c simulation, then opens its waveform in GTKWave.
.PHONY: wave-i2c
wave-i2c: sim-i2c
	apio raw -- gtkwave $(I2C_BUILD)/dump.vcd savedata/i2c_controller_tb.gtkw

$(I2C_BUILD)/i2c_controller_tb.out: savedata/i2c_controller.sv savedata/i2c_controller_tb.sv savedata/i2c_target_model.svh
	@mkdir -p $(@D)
	apio raw -- iverilog -g2012 -I. -o $@ -DVCD_OUTPUT=$(I2C_BUILD)/i2c_controller_tb -DAPIO_SIM=1 savedata/i2c_controller.sv savedata/i2c_controller_tb.sv
