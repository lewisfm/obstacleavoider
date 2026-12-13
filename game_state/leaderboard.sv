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
    output logic [0:4][39:0] current_save_data
);

    logic busy;
    logic stored_already;
    logic loaded;
    logic save;
    logic sorted;
    // State save data.
    logic [0:4][39:0] next_save_data;
    logic [0:4][39:0] loaded_data;
    // Temporary wires to read/write struct member variables without yosys
    // error.   
    savedata::score_t save_data_if;
    savedata::score_t save_data_temp;

    logic [207:0] temp_loaded_data;

    save_load u_save_load (
        .clk(clk),
        .reset(rst),
        .sda_in(sda_in),
        .sda_low(sda_low),
        .scl_low(scl_low),
        .save_data({current_save_data, 8'b0}),
        .loaded_data(temp_loaded_data),
        .busy(busy),
        .save(save)
    );


    // Sorting top 5 scores & next state logic.
    always_comb begin
        loaded_data = temp_loaded_data[207:8];
        sorted = 0;
        next_save_data = current_save_data;
        save_data_if = next_save_data[0];
        save_data_temp = next_save_data[0];
        if (enter) begin
            for (int i = 0; i < 6; i += 1) begin
                if (i != 5) begin
                    save_data_if = next_save_data[i];
                end
                // better time then all before, add to end.
                if (i == 5 & ~sorted) begin
                    for (int y = 1; y < 5; y += 1) begin
                        next_save_data[y - 1] = next_save_data[y];
                    end
                    save_data_temp.player_name = name;
                    save_data_temp.score_time = (minutes * 60) + seconds;
                    next_save_data[4] = save_data_temp;
                    sorted = 1;
                end
                else if ((save_data_if.score_time < (minutes * 60) + seconds) 
                        & i != 0 & ~sorted) begin
                    for (int y = 1; y < i; y += 1) begin
                        next_save_data[y - 1] = next_save_data[y];
                    end
                    save_data_temp.player_name = name;
                    save_data_temp.score_time = (minutes * 60) + seconds; 
                    next_save_data[i - 1] = save_data_temp;
                    sorted = 1;
                end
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
        end
        // Loads data from EEPROM 1st time.
        else if (~busy & ~loaded) begin
            current_save_data <= loaded_data;
            loaded <= 1;
        end
        // Starts keyboard.
        else if (frame_tick & game_state == win_game) begin
            start_keyboard <= 1;
        end
        // If person is finished entering their name updates leaderboard
        // to memory and to top.
        if (frame_tick & game_state == win_game & start_keyboard & enter
                & ~stored_already) begin
            save <= 1;
            current_save_data <= next_save_data;
            stored_already <= 1;
        end
    end

endmodule
