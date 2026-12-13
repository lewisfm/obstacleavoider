// Game state logic, returns 2 wires game_state, 00 is start_screen,
// 01 is in_game, 10 is lose_game, 11 is win_game.
// KNOWN BUG: if a player holds a button for 2 seconds on lose screen
// they can skip start screen.
import game_params::*;
module game_state (
    input logic dead,
    input logic finished,
    input logic pressed,
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic enter,
    output logic new_game,
    output game_states game_state
);

    game_params::game_states next_state, current_state = start_screen;

    logic [7:0] counter;


    // current state logic.
    always_ff @(posedge clk) begin
        if (rst) begin
            current_state <= start_screen;
            counter <= 0;
        end
        else if (frame_tick) begin
            current_state <= next_state;
            // Delay before you can go back to start screen.
            if (current_state == win_game || current_state == lose_game) begin
                if (counter < END_DELAY) begin
                    counter <= counter + 1;
                end
            end
            else begin
                counter <= 0;
            end
        end
    end

    // next state logic.
    always_comb begin
        case (current_state)
            start_screen: next_state = pressed ? in_game : start_screen;
            in_game: next_state = dead ? lose_game :
                                    (finished ? win_game  : in_game);
            lose_game,
            win_game: next_state = (counter >= END_DELAY && pressed && enter) ?
                                        start_screen :
                                        current_state;
            default: next_state = current_state;
        endcase
        game_state = current_state;
        new_game = frame_tick && (next_state == in_game)
                    && (current_state == start_screen);
    end


endmodule
