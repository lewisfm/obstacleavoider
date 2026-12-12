// Logic to get leaderboard info and return sorted leaderboard info.
import game_params::*;
module leaderboard (
    input logic clk,
    input logic rst,
    input logic frame_tick,
    // If they press the enter button they're done typing their name
    input logic enter,
    input logic new_game,
    input logic up,
    input logic down, 
    input logic left,
    input logic right,
    input logic [5:0] seconds,
    input logic [3:0] minutes,

    input logic sda,
    output logic scl,
    input game_state

);

    logic busy;
    logic [0:5][6:0] name;
    save_data_t [0:4] save_data;
    save_data_t [0:4] loaded_data;
    logic save;
    logic start_keyboard;

    // Sorting top 5 scores.
    always_comb begin
        if (enter) begin
            for (int i = 0; i < 5; i += 1) begin
                if ((save_data[i].score_time >= (minutes * 60) + seconds) 
                        | (i == 4)) begin
                    for (int y = 1; y < i; y += 1) begin
                        save_data[y - 1] = loaded_data[y];
                    end
                    save_data[i].name = name;
                    save_data[i].score_time = (minutes * 60) + seconds; 
                end
            end
        end
    end

    save_load u_save_load(.clk(clk), .reset(rst), .sda(sda), .scl(scl),
            .save_data(save_data), .loaded_data(loaded_data), .busy(busy), 
            .save(save));

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            start_keyboard <= 0;
            save <= 0;
        end
        else if (frame_tick & game_state == win_game) begin
            start_keyboard <= 1;
        end
        if (frame_tick & game_state == win_game & start_keyboard & enter) begin
            save <= 1;
            start_keyboard <= 1;
        end
    end

endmodule
