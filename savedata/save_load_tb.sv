`timescale 1ns / 1ps
`include "savedata/i2c_target_model.svh"
module save_load_tb;
    import savedata::print_save;

    logic clk, reset = '1;
    clock_gen cg (.*);

    // tri1 defaults to 1 when not driven to match the pullup on SDA.
    tri1 sda, scl;

    savedata::savedata_t save_data, loaded_data;
    logic busy, save = '0, sda_low, scl_low;

    localparam NSAVEDATA = $bits(save_data) / 8;
    typedef logic [0:NSAVEDATA-1][7:0] savedata_bytes_t;

    savedata_bytes_t test_data_bytes;
    assign test_data_bytes = savedata_bytes_t'(savedata::TEST_DATA);

    assign sda = sda_low ? '0 : 'z;
    assign scl = scl_low ? '0 : 'z;

    save_load dut (
        .clk        (clk),
        .reset      (reset),
        .sda_in     (sda),
        .sda_low    (sda_low),
        .scl_low    (scl_low),
        .save_data  (save_data),
        .loaded_data(loaded_data),
        .busy       (busy),
        .save       (save)
    );

    i2c_target_model #(
        .ADDR(7'b1010_000)
    ) target (
        .sda(sda),
        .scl(scl)
    );

    `include "test_helpers.svh"

    task automatic validate_saved_data();
        for (int i = 0; i < NSAVEDATA; i++) begin
            if (unsigned'(i) % 16 == '0) begin
                assert (target.received.pop_front() === unsigned'(8'(i)))
                else $error("Controller sent wrong address for byte %0d", i);
            end
            assert (target.received.pop_front() === test_data_bytes[i])
            else $error("Controller saved the wrong data for byte %0d", i);
        end
        assert (target.received.size() == 0)
        else $error("%0d extra bytes were saved", target.received.size());
    endtask

    initial begin
        $dumpvars();

        start_test("Test data encoding");
        print_save(savedata::TEST_DATA);

        // TEST: RESETTING THE SAVE LOAD MODULE
        start_test("Reset");

        // Stream contents of test_data from the target.
        for (int i = $bits(savedata::TEST_DATA) / 8 - 1; i >= 0; i--) begin
            target.tx_queue.push_back(savedata::TEST_DATA[i*8+:8]);
        end
        repeat (4) @(posedge clk);

        assert (loaded_data === savedata::EMPTY_DATA)
        else $error("loaded_data should start with the EMPTY_DATA");
        print_save(loaded_data);

        reset = '0;
        @(posedge clk);
        assert (busy)
        else $error("save_load should start busy");

        // TEST: LOADING THE SAVE DATA
        start_test("Loading");
        wait (!busy);

        print_save(loaded_data);
        // The address to read.
        assert (target.received.pop_front() === 8'b0000_0000)
        else $error("Target loaded from the wrong address");
        assert (loaded_data === savedata::TEST_DATA)
        else $error("Failed to receive save data from target");

        // TEST: SAVING WITH EEPROM
        start_test("Saving");
        @(posedge clk);
        save_data = savedata::TEST_DATA;
        save = '1;
        wait (busy);  // wait for the save to start, then deassert.
        save = '0;
        wait (!busy);

        validate_saved_data();


        // TEST: LOADING WITH MISSING EEPROM
        start_test("Loading (missing EEPROM)");

        reset = '1;
        target.nack_control = 1;
        dut.monitor_fault_expected = 1;
        repeat (4) @(posedge clk);
        assert (loaded_data === savedata::EMPTY_DATA)
        else $error("loaded_data should reset to the EMPTY_DATA");

        reset = '0;
        wait (!busy);

        assert (dut.fault_count === 1)
        else $error("expected DUT to fault because of a missing EEPROM");
        assert (loaded_data === savedata::FAIL_DATA)
        else $error("loaded_data should go to FAIL_DATA after a fault");
        print_save(loaded_data);

        // TEST: SAVING WITH MISSING EEPROM
        start_test("Saving (missing EEPROM)");
        @(posedge clk);
        save_data = savedata::TEST_DATA;
        save = '1;
        wait (busy);  // wait for the save to start, then deassert.
        save = '0;
        wait (!busy);

        assert (dut.fault_count === 2)
        else $error("expected DUT to fault because of a missing EEPROM");
        assert (target.received.size() == 0)
        else $error("Controller tried to send bytes to a missing EEPROM");
        target.nack_control = 0;
        dut.monitor_fault_expected = 0;

        // TEST: SAVING WITH RETRIES
        start_test("Saving with retries");
        @(posedge clk);
        save_data = savedata::TEST_DATA;

        save = '1;
        wait (busy);  // wait for the save to start, then deassert.
        save = '0;

        wait (dut.index == 16);
        target.nack_control = 1;
        #5_000_000;  // 5ms, this is how long the device needs to save for IRL.
        target.nack_control = 0;
        wait (!busy);

        validate_saved_data();

        #100_000;
        $finish();
    end

    // Timeout
    initial begin
        #15_000_000;  // 15ms
        $error("Simulation timed out");
        $finish();
    end

endmodule
