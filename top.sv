import game_params::*;
module top (

);


    // Input game sate wires. I need these input wires to be wired.
    logic clk, rst, leftInput, rightInput, upInput, downInput, turbo, frame_tick;

    // Output game state wires
    logic [1:0] game_state; // 00=start screen, 01=in game, 10=lose_game, 11=win_game
    logic [3:0] minutes, scroll_speed; // up (y) scroll speed of map. (speed of car)
    logic [5:0] seconds;
    logic [9:0] car_x; // top-left corner.
    logic [6:0] health;
    // Look in /game_state/game_params.sv for defn. position is top left corner.
    game_params::pothole_screen_t [MAX_POTHOLES -1:0] pothole_positions;
    // TODO: leaderboard and keyboard input, will probably be outputs here.
    game_logic u_game_logic(.clk(clk), .rst(rst), .leftInput(leftInput), 
                            .rightInput(rightInput),
                            .upInput(upInput), .downInput(downInput), 
                            .turbo(turbo), .frame_tick(frame_tick),
                            .pothole_positions(pothole_positions), 
                            .game_state(game_state), 
                            .minutes(minutes), .seconds(seconds), 
                            .car_x(car_x), .scroll_speed(scroll_speed),
                            .health(health));
endmodule
