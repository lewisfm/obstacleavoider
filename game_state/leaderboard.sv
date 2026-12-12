// Logic to get leaderboard info and return sorted leaderboard info.
import game_params::*;
module leaderboard (
    input logic clk,
    input logic rst,
    // If they press the enter button they're done typing their name
    input logic enter,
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
    logic [0:5] name;
    save_data_t save_data;

    keyboard u_keyboard(.clk(clk), .left(left), .right(right), .up(up),
                        .down(down), .name(name));

    always_comb begin
        save_data.name = name;
        save_data.score_time = (minutes * 60) + seconds;
    end

    save_load u_save_load(.clk(clk), .reset(), .sda(sda), .scl(scl),
            .save_data(name), .loaded_data(), .busy(busy));

    always_ff @(posedge clk) begin
        if (frame_tick & game_state == win_game & enter) begin
        end
    end

endmodule
