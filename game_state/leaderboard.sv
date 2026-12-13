// Logic to get leaderboard info and return sorted leaderboard info.
import game_params::*;
module leaderboard (
    input logic clk,
    input logic rst,
    input logic frame_tick,
    // If they press the enter button they're done typing their name
    input logic enter,
    input logic new_game,
    input logic [5:0] seconds,
    input logic [3:0] minutes,
    input logic [1:0] game_state,
    input logic [0:5][4:0] name,
    input logic sda_in,
    output logic sda_low,
    output logic scl_low,
    output logic start_keyboard,
    output savedata::score_t [0:4] current_save_data
);

    logic busy;
    logic stored_already;
    logic loaded;
    logic save;

    // State save data.

    // The save data that will be applied when the current game ends.
    savedata::score_t [0:4] new_save_data;
    // The save data loaded from storage.
    savedata::savedata_t loaded_data;
    savedata::score_t new_score;

    save_load u_save_load (
        .clk(clk),
        .reset(rst),
        .sda_in(sda_in),
        .sda_low(sda_low),
        .scl_low(scl_low),
        .save_data({current_save_data, 8'b0}),
        .loaded_data(loaded_data),
        .busy(busy),
        .save(save)
    );


    // Sorting top 5 scores & next state logic.
    always_comb begin
        new_save_data = current_save_data;
        new_score.player_name = name;
        new_score.score_time = (9'(minutes) * 60) + 9'(seconds);

        // Set up new_save_data as the sorted version of current_save_data.
        // The leaderboard is shown in ascending order, so the shortest time is shown first.

        // Scan from top to bottom to find where the new score should go.
        for (int i = 0; i < $size(new_save_data); i++) begin
            // Have we reached scores that are worse (longer) than this one?
            if (new_score.score_time < new_save_data[i].score_time) begin
                // Move all scores down by one, and put the new score here.
                for (int y = $size(new_save_data)-1; y > i; y--) begin
                    new_save_data[y] = new_save_data[y-1];
                end
                new_save_data[i] = new_score;
                break;
            end
        end
    end

    // Assigning states
    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            start_keyboard <= 0;
            save <= 0;
            stored_already <= 0;
            if (~new_game) begin
                loaded <= 0;
            end
        end  // Loads data from EEPROM 1st time.
        else if (~busy & ~loaded) begin
            current_save_data <= loaded_data.scores;
            loaded <= 1;
        end  // Starts keyboard.
        else if (frame_tick & game_state == win_game) begin
            start_keyboard <= 1;
        end
        // If person is finished entering their name updates leaderboard
        // to memory and to top.
        if (frame_tick & game_state == win_game & start_keyboard & enter & ~stored_already) begin
            save <= 1;
            current_save_data <= new_save_data;
            stored_already <= 1;
        end
    end

endmodule
