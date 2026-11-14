// I2C EEPROM save/load system

module save_load #(
    // Bytes to save/load
    parameter N = 8
) (
    input logic clk,
    input logic reset,

    // I2C bus.
    inout wire sda,
    output logic scl,

    // Module control.
    input logic [N*8-1:0] save_data,
    output logic [N*8-1:0] loaded_data,
    output logic busy,
    input logic save
);
    typedef enum logic [1:0] {
        IDLE,
        READ,
        WRITE_ADDR,
        WRITE_DATA
    } state_t;

    logic sda_low = 0;
    state_t state = IDLE;

    assign sda = sda_low ? 1'b0 : 1'bz;
    assign busy = state != IDLE;

    always_ff @(posedge clk) begin
        if (!busy && save) begin
            state <= WRITE;
        end
    end

endmodule
