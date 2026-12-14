import game_params::*;
module top (
    input logic clock,
    input logic reset,
    output logic vga_clk,
    output logic [5:0] rgb,
    output logic hsync,
    output logic vsync,
    inout wire sda,
    output wire scl,
    output logic [7:0] buttons,
    output logic controller_clock,
    output logic ctrl_latch,
    input logic ctrl_data,
    output logic frame_tick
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
    SB_IO #(
        .PIN_TYPE({TRISTATE, INPUT}),
        .PULLUP  (1'b1)
    ) sda_io (
        .PACKAGE_PIN  (sda),
        .OUTPUT_ENABLE(sda_low),
        .D_OUT_0      (1'b0),
        .D_IN_0       (sda_in)
    );
    SB_IO #(
        .PIN_TYPE({TRISTATE, INPUT}),
        .PULLUP  (1'b1)
    ) scl_io (
        .PACKAGE_PIN  (scl),
        .OUTPUT_ENABLE(scl_low),
        .D_OUT_0      (1'b0)
    );
    `pragma diagnostic pop

    logic button_a, button_b, sel, start, up, down, left, right;
    assign button_a = buttons[7];
    assign button_b = buttons[6];
    assign sel = buttons[5];
    assign start = buttons[4];
    assign up = buttons[3];
    assign down = buttons[2];
    assign left = buttons[1]; // This might be switched...?
    assign right = buttons[0];


    logic enter;
    logic video_enable;
    // Output game state wires
    game_states game_state;  // 00=start screen, 01=in game, 10=lose_game, 11=win_game
    logic [3:0] minutes, scroll_speed;  // up (y) scroll speed of map. (speed of car)
    logic [5:0] seconds;
    logic [9:0] car_x;  // top-left corner.
    logic [6:0] health;
    logic [9:0] COLcounter, ROWcounter;
    // Look in game_params.sv for defn. position is top left corner.
    game_params::pothole_screen_t [MAX_POTHOLES -1:0] potholes;

    // Keyboard cursor
    logic [2:0] cursor_col;
    logic [1:0] cursor_row;

    // World y coordinate
    logic [13:0] curr_y;

    savedata::name_t name;
    savedata::savedata_t save_data;

    logic locked;
    // Hold the game in reset until the PLL output is stable.
    logic rst;
    assign rst = reset | !locked;
SB_PLL40_CORE #(
		.FEEDBACK_PATH("SIMPLE"),
		.DIVR(4'b0000),		// DIVR =  0
		.DIVF(7'b1000010),	// DIVF = 66
		.DIVQ(3'b101),		// DIVQ =  5
		.FILTER_RANGE(3'b001)	// FILTER_RANGE = 1
	) uut (
		.LOCK(locked),
		.RESETB(1'b1),
		.BYPASS(1'b0),
		.REFERENCECLK(clock),
		.PLLOUTCORE(vga_clk)
		);

    logic renderer_hsync, renderer_vsync;
    vga vga_sync (
        .clk       (vga_clk),
        // .reset     (reset),
        .hsync     (renderer_hsync),
        .vsync     (renderer_vsync),
        .col       (COLcounter),
        .row       (ROWcounter),
        .video_on  (video_enable),
        .frame_tick(frame_tick)
    );

    VGA_render #(
        .POTHOLES(MAX_POTHOLES)
    ) renderer (
        .clk        (vga_clk),
        .video      (video_enable),
        .hsync_in   (renderer_hsync),
        .vsync_in   (renderer_vsync),
        .hsync      (hsync),
        .vsync      (vsync),
        .health     (health),
        .minutes    (minutes),
        .seconds    (seconds),
        .car_pos    ({car_x, curr_y[9:0]}),
        .potholes   (potholes),
        .save_data  (save_data),
        .pixel      ({COLcounter, ROWcounter}),
        .state      (game_state),
        .rgb        (rgb)
    );


    // TODO: leaderboard and keyboard input, will probably be outputs here.
    game_logic u_game_logic (
        .clk(vga_clk),
        .rst(rst),
        .leftInput(left),
        .rightInput(right),
        .upInput(up),
        .downInput(down),
        .turbo(button_a),
        .frame_tick(frame_tick),
        .pothole_positions(potholes),
        .game_state(game_state),
        .minutes(minutes),
        .seconds(seconds),
        .car_x(car_x),
        .scroll_speed(scroll_speed),
        .health(health),
        .sda_in,
        .sda_low,
        .scl_low,
        .cursor_col(cursor_col),
        .cursor_row(cursor_row),
        .current_save_data(save_data),
        .name(name),
        .enter(enter),
        .curr_y(curr_y)
    );

    controls u_controls(.latch(ctrl_latch), .clk(clock), .data(ctrl_data),
                        .outputs(buttons), .controller_clock(controller_clock));
endmodule
