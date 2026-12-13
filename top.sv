import game_params::*;
module top (

);


    // Input game state wires. I need these input wires to be wired.
    logic clk, rst, leftInput, rightInput, upInput, downInput, turbo, 
        frame_tick, scl;

    wire sda;

    // Output game state wires
    logic [1:0] game_state; // 00=start screen, 01=in game, 10=lose_game, 11=win_game
    logic [3:0] minutes, scroll_speed; // up (y) scroll speed of map. (speed of car)
    logic [5:0] seconds;
    logic [9:0] car_x; // top-left corner.
    logic [6:0] health;
    // Look in /game_state/game_params.sv for defn. position is top left corner.
    logic [MAX_POTHOLES-1:0][POTHOLE_SCREEN_BITS-1:0] pothole_positions;

    // Keyboard cursor row and col.
    logic [1:0] cursor_row;
    logic [2:0] cursor_col;
    // Current name being added to leaderboard.
    logic [0:5][4:0] name;
    // 1 if leaderboard module is done.
    logic enter;
    // The current leaderboard.
    logic [0:4][39:0] current_save_data;


    game_logic u_game_logic(.clk(clk), .rst(rst), .leftInput(leftInput), 
                            .rightInput(rightInput),
                            .upInput(upInput), .downInput(downInput), 
                            .turbo(turbo), .frame_tick(frame_tick), .sda(sda),
                            .scl(scl),
                            .pothole_positions(pothole_positions), 
                            .game_state(game_state), 
                            .minutes(minutes), .seconds(seconds), 
                            .car_x(car_x), .scroll_speed(scroll_speed),
                            .health(health), .cursor_row(cursor_row),
                            .cursor_col(cursor_col), .name(name),
                            .enter(enter), 
                            .current_save_data(current_save_data));
endmodule
