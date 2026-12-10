`timescale 1ns / 1ps
`default_nettype none
`include "savedata/i2c_target_model.svh"

module i2c_controller_tb;
    // Device clocks at 12 MHz, SCL needs to run at 100 KHz.
    localparam CLK_DIV = 120;
    localparam logic [6:0] TARGET_ADDR = 7'b1010_000;
    localparam TEST_DATA = 8'b1011_0111;
    localparam TEST_DATA2 = 8'b0100_0110;

    logic clk = '0, reset = '1;
    // 1 / (12 MHz) = 83.33 ns period -> 41.667 ns half-period
    always #41.667 clk = ~clk;  // Clock generator.

    // tri1 defaults to 1 when not driven to match the pullup on SDA.
    tri1 sda, scl;

    logic ready, command_nack = '0, command_send = '0, response_nack;
    logic [7:0] command_data = '0, response_data;
    i2c::command_t command = i2c::CMD_IDLE;

    i2c_controller #(.CLK_DIV(CLK_DIV)) dut (.*);

    i2c_target_model #(
        .ADDR(7'b1010_000)
    ) target (
        .sda(sda),
        .scl(scl)
    );

    typedef logic [8*32-1:0] testname_t;
    integer test_num = 0;
    testname_t test_name = "idle";  // 32 chars
    task automatic start_test(input testname_t name);
        test_name = name;
        test_num += 1;
        $display("[%0t] TEST %0d: --- %0s ---", $time, test_num, name);
    endtask

    task automatic test_idle();
        // If we don't give it any inputs it should stay in idle.
        do @(posedge clk); while (!ready);
        command_send <= '0;
        command <= i2c::CMD_IDLE;
        repeat (2) begin
            @(posedge clk);
            assert (ready)
            else $error("controller left idle w/o command");
        end

        // Even sending the idle command should make it busy (async).
        command_send = '1;
        #1
            assert (!ready)
            else $error("controller wasn't made busy when sending cmd");
        command_send = '0;
    endtask

    // Wait for the controller to idle, then send a command.
    task automatic send(input i2c::command_t cmd, input logic [7:0] data = '0,
                        input logic nack = '0,
                        // If true, wait for the controller to idle again.
                        input bit await = 1);
        do @(posedge clk); while (!ready);
        command <= cmd;
        command_data <= data;
        command_nack <= nack;
        command_send <= '1;
        @(posedge clk);
        command_send <= '0;
        command <= i2c::CMD_IDLE;
        if (await) do @(posedge clk); while (!ready);
    endtask


    logic [7:0] received;
    initial begin
        $dumpvars();

        repeat (2) @(posedge clk);
        reset = '0;
        @(posedge clk);

        assert (sda == '1)
        else $error("SDA should init to 1");  // so we can generate START

        test_idle();

        // Start.
        start_test("Starting");
        send(i2c::CMD_START, .await(0));

        do @(posedge clk); while (scl);
        assert (sda == '0)
        else $error("start condition was not generated before scl fell");
        assert (target.starts == 1)
        else $error("target wasn't started");

        // Addressing test
        start_test("Addressing");
        send(i2c::CMD_WRITE, .data({TARGET_ADDR, 1'b0}));
        assert (!response_nack)
        else $error("target nacked on control byte");
        assert (target.active)
        else $error("i2c controller didn't activate the target");

        // Sending data test.
        start_test("Writing (c->t)");
        send(i2c::CMD_WRITE, .data(TEST_DATA));
        received = target.received.pop_front();
        assert (!response_nack)
        else $error("target unexpectedly NACKed on test data byte");
        assert (received == TEST_DATA)
        else $error("target reported getting %b instead of %b", received, TEST_DATA);
        assert (target.active)
        else $error("target should still be active after writing data");

        // Target NACKs the controller after writing.
        start_test("Target NACKs controller");
        target.nack_write = 1;
        send(i2c::CMD_WRITE, .data(TEST_DATA2));
        target.nack_write = 0;
        received = target.received.pop_front();
        assert (response_nack)
        else $error("controller didn't see the target's NACK");
        assert (received == TEST_DATA2)
        else $error("target reported getting %b instead of %b", received, TEST_DATA2);
        assert (target.active)
        else $error("target should still be active after writing data");

        // Repeated start.
        start_test("Repeated start");
        send(i2c::CMD_START);
        assert (!target.active)
        else $error("target shouldn't be active immediately after repeated start");
        target.tx_queue.push_back(TEST_DATA2);
        target.tx_queue.push_back(TEST_DATA);

        send(i2c::CMD_WRITE, .data({TARGET_ADDR, 1'b1}));
        assert (target.starts == 2)
        else $error("target wasn't started");
        assert (target.active)
        else $error("target wasn't activated");

        // Receiving data test.
        start_test("Controller reads (t->c)");
        send(i2c::CMD_READ);
        assert (!target.nacked)
        else $error("controller unexpectedly nacked while reading");
        assert (response_data == TEST_DATA2)
        else $error("controller reported getting %b instead of %b", response_data, TEST_DATA2);
        assert (target.active)
        else $error("target should still be active after reading data");

        // Controller NACKs the target after reading.
        start_test("Controller reads + NACKs");
        send(i2c::CMD_READ, .nack(1));
        assert (target.nacked)
        else $error("controller should have nacked the target");

        // Sending the wrong address.
        start_test("Wrong address");
        send(i2c::CMD_START);
        send(i2c::CMD_WRITE, .data({6'b111111, 1'b0}));
        assert (response_nack)
        else $error("target should have nacked the controller (wrong addr)");


        start_test("Stopping");
        send(i2c::CMD_STOP, .await(1));
        assert (!target.started)
        else $error("target didn't see the STOP");
        assert (!target.active)
        else $error("STOP failed to deactivate the target");

        #100;

        $finish();
    end

endmodule
