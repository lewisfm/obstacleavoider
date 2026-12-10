import game_params::*;
module game_state (
    // 00 is no input, 01 is start, 10 is death, 11 is win
    input logic [1:0] in,
    input logic clk,
    input logic rst,
    input logic frame_tick,
    output logic new_game,
    output logic [1:0] game_state
);

    game_params::game_states next_state, current_state = start_screen;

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
            default: next_state = current_state;
        endcase
        game_state = current_state;
        new_game = frame_tick && (next_state == in_game) 
                    && (current_state == start_screen);
    end


endmodule
