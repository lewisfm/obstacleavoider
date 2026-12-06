module i2c_target_model #(
    // Address the target should respond to. Technically the EEPROM has multiple of these, but this
    // should be good enough for testing.
    parameter logic [6:0] ADDR
) (
    inout wire sda,
    input wire scl
);
    logic sda_low = '0;
    assign sda = sda_low ? '0 : 'z;

    // Queue of the most recently received data.
    logic [7:0] received[$];
    // Data that will be sent when the controller reads.
    logic [7:0] tx_queue[$];

    // If true, always nacks the control byte, even if it's the right address.
    bit nack_control = 0;
    bit active = 0;
endmodule
