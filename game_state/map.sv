// Logic to get current world y. Returns 14 bit bus containing world y coord
// of car.
module map (
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic new_game,
    input logic [3:0] scroll_speed,
    output logic [13:0] curr_y
);

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            curr_y <= 200;
        end
        else if (frame_tick) begin
            curr_y <= curr_y + {10'b0, scroll_speed};
        end
    end


endmodule

