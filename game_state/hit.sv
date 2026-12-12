// Calculates hit damage each frame. 
module hit (
    input logic is_hit,
    input logic clk,
    input logic rst,
    input logic new_game,
    input logic frame_tick,
    output logic [6:0] dmg
);

    logic [46:0] random_num;
    rng u_rng (.clk(clk), .rst(rst), .new_game(new_game), 
                .random_num(random_num));

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            dmg <= 7'b0;
        end
        else if (frame_tick) begin
            if (is_hit) begin
                dmg <= random_num[6:0];
            end
            else begin
                dmg <= 7'b0;
            end
        end
    end

endmodule



