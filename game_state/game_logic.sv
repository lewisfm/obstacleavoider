module game_logic (
    input logic clk,
    input logic rst,

);

    // How can I get frames?
    logic [6:0] dmg;
    logic [15:0] random_num;

    rng u_rng(.clk(clk), .rst(rst), .random_num(random_num));
    game_state u_game_state(.in(), .clk(clk), .rst(rst));
    map u_map(.clk(clk), .rst(rst), .frame_tick(frame_tick));
    potholes u_potholes(.clk(clk), .rst(rst), 
                        .random_num(random_num), .pothole_positions());
    car u_car(.clk(clk), .rst(rst), .car_x(), .scroll_speed());
    health u_health(.hit_amount(dmg), .rst(rst), .clk(clk), .health(health));
    hit u_hit(.is_hit(), .clk(clk), .rst(rst), .dmg(dmg));
    xy_speed u_xy_speed(.rst(rst), .clk(clk), .frame_tick(frame_tick),
                        .left(), .right(), .up(), .down(),
                        .turbo(), .y_speed(y_speed), .x_speed(x_speed));

endmodule