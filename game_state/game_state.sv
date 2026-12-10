module game_state 
    import game_params::*;
(
    // 00 is no input, 01 is start, 10 is death, 11 is win
    input logic [1:0] in,
    input logic clk,
    input logic rst,
    input logic frame_tick,
    output logic new_game,
    output logic [1:0] game_state
);

    game_states next_state, current_state;

    always_ff @(posedge clk) begin
        if (rst) begin
            current_state <= start_screen;
        end
        else if (frame_tick) begin
            current_state <= next_state;
        end
    end
    
    always_comb begin
        case (in)
            2'b00: next_state = current_state;
            2'b01: next_state = (current_state == start_screen) ? 
                                in_game :
                                current_state;
            2'b10: next_state = (current_state == in_game) ?
                                lose_game :
                                current_state;
            2'b11: next_state = (current_state == in_game) ?
                                win_game :
                                current_state;
            default: current_state = current_state;
        endcase
        game_state = current_state;
        if (next_state == in_game && current_state == start_screen) begin
            new_game = 1;
        end
        else begin
            new_game = 0;
        end
    end


endmodule