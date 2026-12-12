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
    output game_params::pothole_screen_t [MAX_POTHOLES - 1:0] pothole_positions,
    output logic [1:0] game_state,
    output logic [3:0] minutes,
    output logic [5:0] seconds,
    output logic [9:0] car_x,
    output logic [3:0] scroll_speed,
    output logic [6:0] health
);

    logic [6:0] dmg;
    logic [13:0] curr_y;
    logic new_game, is_hit, curr_input, finished, dead, pressed, game_tick;
    assign curr_input = leftInput | rightInput | upInput | downInput | turbo;

    // So in-game logic only goes during the actual game
    assign game_tick = frame_tick && (game_state == in_game);

    game_params::pothole_t pothole_positions_w;

    convert_to_screen u_convert_to_screen (.curr_y(curr_y),
                                            .pothole_positions_w(pothole_positions_w),
                                            .pothole_positions(pothole_positions));
    state_input u_state_input (.clk(clk), .rst(rst), .y_position(curr_y),
                                .health(health), .curr_input(curr_input), 
                                .dead(dead), .pressed(pressed),
                                .finished(finished), .new_game(new_game));
    game_state u_game_state(.pressed(pressed), .finished(finished), .dead(dead),
                            .clk(clk), .rst(rst), .frame_tick(frame_tick),
                            .new_game(new_game), .game_state(game_state));
    map u_map(.clk(clk), .rst(rst), .frame_tick(game_tick), .new_game(new_game),
                .scroll_speed(scroll_speed), .curr_y(curr_y));
    potholes u_potholes(.clk(clk), .rst(rst), .frame_tick(game_tick), .curr_y(curr_y),
                        .new_game(new_game), .pothole_positions(pothole_positions_w));
    car u_car(.clk(clk), .rst(rst), .frame_tick(game_tick), .left(leftInput),
                .right(rightInput), .up(upInput),  .down(downInput), .turbo(turbo), 
                .car_x(car_x), .new_game(new_game), .scroll_speed(scroll_speed));
    health u_health(.hit_amount(dmg), .rst(rst), .clk(clk), .health(health),
                    .frame_tick(game_tick), .new_game(new_game));
    is_hit u_is_hit(.clk(clk), .rst(rst), .frame_tick(game_tick), 
                    .car_x(car_x), .curr_y(curr_y), .new_game(new_game),
                    .pothole_positions(pothole_positions_w), .is_hit(is_hit));
    hit u_hit(.is_hit(is_hit), .clk(clk), .rst(rst), .new_game(new_game), 
                .frame_tick(game_tick), .dmg(dmg));  
    timer u_timer(.clk(clk), .frame_tick(game_tick), .rst(rst),
                    .new_game(new_game), .minutes(minutes), .seconds(seconds));

    
    // Leaderboard component
    keyboard u_keyboard();
    leaderboard u_leaderboard();

    

endmodule
