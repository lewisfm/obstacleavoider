`timescale 1ns / 1ps
package clock;
    // Game logic clock, from the PLL in top.sv.
    localparam int CLK_RATE = 25_125_000; // 25.125 MHz
`ifndef SYNTHESIS
    localparam realtime CLK_PERIOD = 1s / real'(CLK_RATE);
    localparam realtime HALF_CLK = CLK_PERIOD / 2.0;
`endif

    localparam int I2C_CLK_RATE = 100_000; // 100 kHz
    localparam int I2C_CLK_DIV = CLK_RATE / I2C_CLK_RATE;
endpackage

`ifndef SYNTHESIS
// Used in simulation (ONLY!) for when fake but plausible clock signals are needed.
module clock_gen (
    output logic clk = '0
);
    always #(clock::HALF_CLK) clk = ~clk;
endmodule
`endif
