module state_input 
    import game_params::*;
(
    input logic clk,
    input logic rst,
    input logic curr_input,
    input logic [13:0] y_position,
    input logic new_game,
    input logic [6:0] health,
    output logic [1:0] state_input
);

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            state_input <= 2'b00;
        end
        else if (y_position >= FINISH_Y) begin
            state_input <= 2'b11;
        end
        else if (health <= 0) begin
            state_input <= 2'b10;
        end
        else if (curr_input) begin
            state_input <= 2'b01;
        end
        else begin
            state_input <= 2'b00;
        end
    end
endmodule
