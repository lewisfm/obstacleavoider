// Top module for game_state, instantiated the other modules using inputs from
// top and returns outputs other sections need.
import game_params::*;
module game_logic (
    input logic clk,
    input logic rst,
    input logic sda_in,
    output logic sda_low,
    output logic scl_low,
    // I need these inputs and frame_tick, have everything else
    input logic leftInput,
    input logic rightInput,
    input logic upInput,
    input logic downInput,
    input logic turbo,
    input logic frame_tick,
    output pothole_screen_t [MAX_POTHOLES - 1:0] pothole_positions,
    output game_states game_state,
    output logic [3:0] minutes,
    output logic [5:0] seconds,
    output logic [9:0] car_x,
    output logic [3:0] scroll_speed,
    output logic [6:0] health,
    output logic [1:0] cursor_row,
    output logic [2:0] cursor_col,
    output savedata::name_t name,
    output logic enter,
    output savedata::savedata_t current_save_data,
    output logic [13:0] curr_y
);

    logic [6:0] dmg;
    logic new_game, is_hit, curr_input, finished, dead, pressed, game_tick;
    assign curr_input = leftInput | rightInput | upInput | downInput | turbo;
    // Signal to start keyboard.
    logic start_keyboard;

    // Signal for the rising edge of a press, so presses are not double
    // counted in keyboard, same for directional inputs.
    logic press_turbo;
    logic press_left;
    logic press_right;
    logic press_down;
    logic press_up;

    // So in-game logic only goes during the actual game
    assign game_tick = frame_tick && (game_state == in_game);

    pothole_t [MAX_POTHOLES - 1:0] pothole_positions_w;

    convert_to_screen u_convert_to_screen (.clk(clk), .rst(rst), .new_game(new_game),
                                            .curr_y(curr_y), .frame_tick(frame_tick),
                                            .pothole_positions_w(pothole_positions_w),
                                            .pothole_positions(pothole_positions));
    state_input u_state_input (.clk(clk), .rst(rst), .y_position(curr_y),
                                .health(health), .curr_input(curr_input),
                                .dead(dead), .pressed(pressed), .car_x(car_x),
                                .finished(finished), .new_game(new_game));
    game_state u_game_state(.pressed(pressed), .finished(finished), .dead(dead),
                            .clk(clk), .rst(rst), .frame_tick(frame_tick),
                            .new_game(new_game), .game_state(game_state),
                            .enter(enter));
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
    rising_edge_inputs  u_rising_edge_inputs (
        .clk        (clk),
        .rst        (rst),
        .new_game   (new_game),
        .frame_tick (frame_tick),
        .turboInput (turbo),
        .leftInput  (leftInput),
        .upInput    (upInput),
        .rightInput (rightInput),
        .downInput  (downInput),
        .press_left (press_left),
        .press_right(press_right),
        .press_up   (press_up),
        .press_turbo(press_turbo),
        .press_down (press_down)
    );
    keyboard u_keyboard(.clk(clk), .rst(rst), .frame_tick(frame_tick),
                            .new_game(new_game), .up(press_up), .down(press_down),
                            .left(press_left), .right(press_right),
                            .press(press_turbo), .start_keyboard(start_keyboard),
                            .game_state(game_state), .cursor_row(cursor_row),
                            .cursor_col(cursor_col), .name(name), .enter(enter));
    leaderboard u_leaderboard(.clk(clk), .rst(rst), .sda_in(sda_in),
                            .frame_tick(frame_tick),
                            .new_game(new_game), .seconds(seconds),
                            .sda_low(sda_low), .scl_low(scl_low),
                            .minutes(minutes), .start_keyboard(start_keyboard),
                            .game_state(game_state), .name(name), .enter(enter),
                            .current_save_data(current_save_data));



endmodule
