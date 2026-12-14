package game_params;

    // Positions
    localparam SCREEN_W = 640;
    localparam MAX_X = 440;
    localparam MIN_X = 0;
    localparam MAX_Y = 16120;
    localparam FINISH_Y = 16000;
    localparam MIN_Y = 0;
    localparam SCREEN_H = 480;
    localparam logic [9:0] CAR_Y = 300;
    localparam TRACK_LEN = 16000;
    localparam TOP_Y_DISTANCE_TO_CURR_Y = 340;

    // Delay before user can exit game over/win screen.
    localparam END_DELAY = 120;

    // Health + hit logic
    localparam MAX_HEALTH = 100;
    localparam HIT_COOLDOWN = 60;

    // Speed
    localparam MAX_X_SPEED = 3;
    localparam MIN_X_SPEED = -3;
    localparam MAX_Y_SPEED = 4;
    localparam MIN_Y_SPEED = 0;
    localparam MAX_Y_SPEED_TURBO = 8;
    localparam CRUISE_Y_SPEED = 2;
    typedef logic signed [5:0] speed_t;

    // Acceleration
    localparam X_ACCEL = 6;
    localparam Y_ACCEL = 3;
    localparam TURBO_Y_ACCEL = 6;

    // Need real settings.
    localparam logic [5:0] POTHOLE_W0 = 30;
    localparam logic [5:0] POTHOLE_W1 = 30;
    localparam logic [5:0] POTHOLE_W2 = 30;
    localparam logic [5:0] POTHOLE_H0 = 30;
    localparam logic [5:0] POTHOLE_H1 = 30;
    localparam logic [5:0] POTHOLE_H2 = 30;   // already there
    localparam CAR_W = 61;
    localparam CAR_H = 103;
    localparam MAX_POTHOLES = 2;
    localparam MIN_Y_DISTANCE_TO_POTHOLES = 40;
    localparam BOTTOM_Y_DISTANCE_TO_CURR_Y = -100;

    // Keyboard params.
    localparam ENTER_LOCATION = 27;
    localparam KEYBOARD_ROWS = 4;
    localparam KEYBOARD_COLS = 7;


    // Pothole struct
    typedef struct packed {
        logic active;
        logic been_hit;
        logic [1:0] size;
        logic [9:0] x;
        logic [14:0] y;
    } pothole_t;

    // Screen pothole struct
    typedef struct packed {
        logic active;
        logic signed [10:0] size;
        logic signed [10:0] x;
        logic signed [10:0] y;
    } pothole_screen_t;

    // Game states
    typedef enum logic [1:0] {
        start_screen = 2'b00,
        in_game = 2'b01,
        lose_game = 2'b10,
        win_game = 2'b11
    } game_states;

endpackage
