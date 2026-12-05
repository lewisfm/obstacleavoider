module i2c_controller_tb;
    import i2c_pkg::*;

    logic clk = '0;
    logic reset, ready, command_nack = '0, command_send = '0, response_nack;
    logic [7:0] command_data = '0, response_data;
    i2c_command_t command = I2C_IDLE;
    wire sda, scl;

    i2c_controller dut (
        .clk          (clk),
        .reset        (reset),
        .sda          (sda),
        .scl          (scl),
        .ready        (ready),
        .command      (command),
        .command_data (command_data),
        .command_nack (command_nack),
        .command_send (command_send),
        .response_data(response_data),
        .response_nack(response_nack)
    );

    always begin
        #10;
        clk <= ~clk;
    end

    initial begin
        $dumpvars(0, i2c_controller_tb);

        reset = '1;
        #15;
        reset = '0;
        #10;

        #100;
        $finish();
    end

endmodule
