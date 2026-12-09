module map 
    import game_params::*;
(
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic new_game,
    input logic [2:0] scroll_speed,
    output logic curr_y
);

    always_ff @(posedge frame_tick) begin
        if (rst | new_game) begin
            curr_y <= 40;
        end
        else begin
            curr_y <= curr_y + scroll_speed;
        end
    end

endmodule