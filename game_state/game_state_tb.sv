`timescale 1ns / 1ps
`include "savedata/eeprom_model.svh"

module game_state_tb ();
    `include "test_helpers.svh"

    import game_params::*;


    logic clk;
    logic rst = '1;

    clock_gen cg (.*);

    // This isn't actually the clock you'd use for VGA, it's just for testing.
    logic frame_tick;
    vga vga (
        .clk       (clk),
        .reset     (rst),
        .frame_tick(frame_tick)
    );
    logic new_game;
    game_states game_state;
    logic resetted = 0;
    always_ff @(posedge clk) begin
        if (rst == 1 & ~resetted) begin
            resetted <= 1;
            rst <= 0;
        end
    end
    logic finished, pressed, dead = '0;


    game_state dut(.clk(clk), .dead(dead), .finished(finished), .pressed(pressed),
                    .rst(rst), .frame_tick(frame_tick), .new_game(new_game),
                    .game_state(game_state));

    initial begin

        start_test("Start state");

        assert (game_state == start_screen)
        else $error("Before data is loaded, leaderboard should show placeholder data");
        
    end
endmodule

