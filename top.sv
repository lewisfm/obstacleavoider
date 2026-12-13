import game_params::*;
module top (
    inout wire sda,
    output wire scl
);
    // Tristate pin: IO port that outputs D_OUT_0 only when OUTPUT_ENABLE is enabled.
    localparam TRISTATE = 4'b1010;
    // Input pin: The input is available at D_IN_0.
    localparam INPUT = 2'b01;

    logic sda_low, sda_in, scl_low;
    // SB_IO has many ports don't matter for us.
    `pragma diagnostic push
    `pragma diagnostic ignore="-Wunconnected-input-port"
    `pragma diagnostic ignore="-Wunconnected-output-port"
    SB_IO #(.PIN_TYPE({TRISTATE, INPUT}), .PULLUP(1'b1)) sda_io (
        .PACKAGE_PIN      (sda),
        .OUTPUT_ENABLE    (sda_low),
        .D_OUT_0          (1'b0),
        .D_IN_0           (sda_in)
    );
    SB_IO #(.PIN_TYPE({TRISTATE, INPUT}), .PULLUP(1'b1)) scl_io (
        .PACKAGE_PIN      (scl),
        .OUTPUT_ENABLE    (scl_low),
        .D_OUT_0          (1'b0)
    );
    `pragma diagnostic pop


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
                            .health(health), .sda_in, .sda_low, .scl_low);
endmodule
