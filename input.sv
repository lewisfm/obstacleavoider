
module controls (
    output logic latch,
    input logic clk,
    output logic controller_clock,
    input logic data,
    output logic [7:0] outputs
);

    logic [20:0] counter = 21'd0;
    logic NESclk;
    logic [11:0] NEScount;

    logic [7:0] shift_reg = 8'hFF;
    logic [7:0] buttons = 8'hFF;

    // Counter resets every 25 ms
    always_ff @(posedge clk) begin
        if (counter == 21'd1199999)
            counter <= 21'd0;
        else
            counter <= counter + 1'b1;
    end

    // Generate NES timing signals
    assign NESclk = counter[8];
    assign NEScount = counter[20:9];

    // Generate latch pulse
    assign latch = (NEScount == 12'd0);

    // Generate eight controller clock pulses
    assign controller_clock = NESclk &
                   (NEScount >= 12'd1) &
                   (NEScount <= 12'd8);

    // Read the NES controller data
    always_ff @(posedge clk) begin
        if ((NEScount >= 12'd1) &&
            (NEScount <= 12'd8) &&
            (counter[8:0] == 9'd255)) begin

            // Shift in the next button value
            shift_reg <= {shift_reg[6:0], data};

            // Store all eight button values
            if (NEScount == 12'd8)
                buttons <= {shift_reg[6:0], data};
        end
    end

    // Convert active-low buttons to active-high LEDs
    assign outputs = ~buttons;

endmodule
