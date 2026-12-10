import game_params::*;
module game_logic (
    input logic clk,
    input logic rst,
    // I need these inputs and frame_tick, have everything else
    input logic leftInput,
    input logic rightInput,
    input logic upInput,
    input logic downInput,
    input logic turbo,
    input logic frame_tick,
    output logic pothole_positions,
    output logic [1:0] game_state,
    output logic [3:0] minutes,
    output logic [5:0] seconds,
    output logic [8:0] curr_x,
    output logic [2:0] scroll_speed,
    output logic [6:0] health
);

    // Left to do: leaderboard.

    logic [6:0] dmg;
    logic [1:0] state_input;
    logic curr_input; 
    assign curr_input = leftInput | rightInput | upInput | downInput | turbo;
    logic [13:0] curr_y;
    logic new_game;

    // So in-game logic only goes during the actual game
    logic game_tick;
    assign game_tick = frame_tick && (game_state == in_game);


    state_input u_state_input (.clk(clk), .rst(rst), .y_position(y_position),
                                .health(health), .curr_input(curr_input), 
                                .state_input(state_input), .new_game(new_game));
    game_state u_game_state(.in(state_input), .clk(clk), .rst(rst), .frame_tick(frame_tick),
                            .new_game(new_game), .game_state(game_state));
    map u_map(.clk(clk), .rst(rst), .frame_tick(game_tick), .new_game(new_game),
                .scroll_speed(scroll_speed), .curr_y(curr_y));
    potholes u_potholes(.clk(clk), .rst(rst), .frame_tick(game_tick), .curr_y(curr_y),
                        .new_game(new_game), .pothole_positions(pothole_positions));
    car u_car(.clk(clk), .rst(rst), .frame_tick(game_tick), .left(left),
                .right(right), .up(up),  .down(down), .turbo(turbo), 
                .car_x(car_x), .new_game(new_game), .scroll_speed(scroll_speed));
    health u_health(.hit_amount(dmg), .rst(rst), .clk(clk), .health(health),
                    .frame_tick(game_tick), .new_game(new_game));
    is_hit u_is_hit(.clk(clk), .rst(rst), .frame_tick(game_tick), 
                    .car_x(car_x), .curr_y(curr_y), .new_game(new_game),
                    .pothole_positions(pothole_positions), .is_hit(is_hit));
    hit u_hit(.is_hit(is_hit), .clk(clk), .rst(rst), .new_game(new_game), 
                .frame_tick(game_tick), .dmg(dmg));  
    timer u_timer(.clk(clk), .frame_tick(game_tick), .rst(rst),
                    .new_game(new_game), .minutes(minutes), .seconds(seconds));

endmodule