`timescale 1ns / 1ps
`include "savedata/eeprom_model.svh"

module leaderboard_tb ();
    `include "test_helpers.svh"

    import savedata::savedata_t;
    import savedata::name;
    import savedata::print_save;

    savedata_t updated_save;
    assign updated_save = {
        {
            {name("Lewis"), 10'd100},
            {name("Tadgh"), 10'd200},
            {name("Tsting"), 10'd250},
            {name("Ivan"), 10'd300},
            {name("Matthw"), 10'd400}
        },
        8'b0
    };

    logic sda_in, sda_low, scl_low;
    logic clk, rst = '0;

    clock_gen cg (.*);

    eeprom_model eeprom (
        .sda_in (sda_in),
        .sda_low(sda_low),
        .scl_low(scl_low)
    );

    // This isn't actually the clock you'd use for VGA, it's just for testing.
    logic frame_tick;
    vga vga (
        .clk       (clk),
        .reset     (rst),
        .frame_tick(frame_tick)
    );

    logic enter = '0, new_game = '0, start_keyboard;
    savedata::score_t [0:4] current_save_data;
    logic [5:0] seconds = '0;
    logic [3:0] minutes = '0;
    game_params::game_states game_state = game_params::start_screen;
    savedata::name_t name_inp = '0;
    // Copies of the save data constants, because iverilog can't select members of a parameter.
    savedata_t empty_data = savedata::EMPTY_DATA, test_data = savedata::TEST_DATA;

    leaderboard dut (
        .clk              (clk),
        .rst              (rst),
        .frame_tick       (frame_tick),
        .enter            (enter),
        .new_game         (new_game),
        .seconds          (seconds),
        .minutes          (minutes),
        .game_state       (game_state),
        .name             (name_inp),
        .sda_in           (sda_in),
        .sda_low          (sda_low),
        .scl_low          (scl_low),
        .start_keyboard   (start_keyboard),
        .current_save_data(current_save_data)
    );

    initial begin
        $dumpvars();

        rst = '1;
        repeat (4) @(posedge clk);
        rst = '0;

        start_test("Reset");

        assert (current_save_data == empty_data.scores)
        else $error("Before data is loaded, leaderboard should show placeholder data");

        assert (!start_keyboard)
        else $error("The keyboard shouldn't be shown until we win");

        start_test("Load");

        wait (dut.loaded);

        assert (current_save_data == test_data.scores)
        else $error("Leaderboard should load the save data");

        start_test("Keyboard on win");

        game_state = game_params::win_game;
        do @(posedge clk); while (!frame_tick);
        @(negedge clk);

        assert (start_keyboard)
        else $error("Keyboard should open when you win the game");


        start_test("Save data insert on win");

        name_inp = name("Tsting");
        minutes = 4'd4;
        seconds = 6'd10;
        enter = '1;

        do @(posedge clk); while (!frame_tick);
        @(negedge clk);

        print_save(savedata_t'({current_save_data, 8'b0}));

        assert (current_save_data === updated_save.scores)
        else $error("Save data didn't update with the new score");

        @(negedge dut.busy);
        wait (!eeprom.busy);

        print_save(eeprom.saved_data);
        assert (eeprom.saved_data === updated_save)
        else $error("Leaderboard didn't save the expected data");


        #10_000;
        $finish();
    end

    // Timeout
    initial begin
        #100_000_000;  // 100ms
        $error("Simulation timed out");
        $finish();
    end
endmodule
