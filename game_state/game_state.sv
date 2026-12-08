module game_state (
    // 00 is no input, 01 is start, 10 is death, 11 is win
    logic input [1:0] in,
    logic input clk,
    logic input rst,
    logic output [1:0] game_state
);

    typedef enum logic [1:0] {
        start_screen = 2'b00, 
        in_game = 2'b01, 
        lose_game = 2'b10,
        win_game = 2'b11
    } game_states;
    game_states next_state, current_state;

    always_ff @(posedge clk) begin
        if (rst) begin
            current_state <= start_screen;
        end
        else begin
            next_state <= current_state;
        end
    end

    always_comb begin
        case (in)
            2'b00: next_state = current_state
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
    end


endmodule