module health  
    import game_params::*;
(
    // Setting to a crazy bit amount so no overflows issues.
    input logic [6:0] hit_amount,
    input logic rst,
    input logic frame_tick,
    input logic clk,
    input logic new_game,
    output logic [6:0] health
);

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            health <= MAX_HEALTH;
        end
        else if (frame_tick && hit_amount >= 0) begin
            if (hit_amount >= health) begin
                health <= '0;
            end
            else begin
                health <= health - hit_amount[6:0];
            end
        end
    end
endmodule