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
    output logics [3:0] minutes,
    output logic [5:0] seconds,
    output logic [13:0] curr_y,
    output logic [9:0] curr_x,
    output logic [6:0] health
);

    // Left to do: map, potholes coordinates, is_hit, leaderboard.

    logic [6:0] dmg;
    logic [15:0] random_num;
    logic [1:0] state_input;
    logic curr_input = leftInput | rightInput | upInput | downInput | boost;
    logic [2:0] scroll_speed;


    state_input u_state_input (.clk(clk), .rst(rst), .y_position(y_position),
                                .curr_input(curr_input), 
                                .state_input(state_input));
    rng u_rng(.clk(clk), .rst(rst), .random_num(random_num));
    game_state u_game_state(.in(state_input), .clk(clk), .rst(rst),
                            .game_state(game_state));
    map u_map(.clk(clk), .rst(rst), .frame_tick(frame_tick), 
                .scroll_speed(scroll_speed), .curr_y(curr_y));
    potholes u_potholes(.clk(clk), .rst(rst), .random_num(random_num), 
                        .pothole_positions(pothole_positions));
    car u_car(.clk(clk), .rst(rst), .left(left), .right(right), .up(up), 
                .down(down), .turbo(turbo), .car_x(car_x), 
                .scroll_speed(scroll_speed));
    health u_health(.hit_amount(dmg), .rst(rst), .clk(clk), .health(health));
    is_hit u_is_hit(.clk(clk), .rst(rst) .frame_tick(frame_tick), 
                    .curr_x(car_x), .curr_y(curr_y), 
                    .pothole_positions(pothole_positions), .is_hit(is_hit))
    hit u_hit(.is_hit(is_hit), .clk(clk), .rst(rst), .dmg(dmg));  
    timer u_timer(.frame_tick(frame_tick), .rst(rst), 
                    .stop(game_state[1]), .minutes(minutes), 
                    .seconds(seconds))

endmodule