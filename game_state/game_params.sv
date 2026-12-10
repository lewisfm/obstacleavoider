package game_params;
    localparam SCREEN_W = 640;
    localparam MAX_X = 640;
    localparam MIN_X = 0;
    localparam MAX_Y = 16120;
    localparam FINISH_Y = 16000;
    localparam MIN_Y = 0;
    localparam SCREEN_H = 480;
    localparam CAR_Y = 400;
    localparam TRACK_LEN = 16000;
    localparam TOP_Y_DISTANCE_TO_CURR_Y = 440;
    localparam MAX_HEALTH = 100;
    localparam MAX_X_SPEED = 3;
    localparam MIN_X_SPEED = 0;
    localparam MAX_X_SPEED_TURBO = 6;
    localparam MAX_Y_SPEED = 4;
    localparam MIN_Y_SPEED = 0;
    localparam MAX_Y_SPEED_TURBO = 8;
    localparam X_ACCEL_SPEED = 6;
    localparam Y_ACCEL_SPEED = 2;
    localparam BOOST_X_ACCEL_SPEED = 4;
    localparam BOOST_Y_ACCEL_SPEED = 3;
    localparam HIT_COOLDOWN = 60; 
    // Need real setting.
    localparam logic [5:0] POTHOLE_W [3] = '{16, 24, 32};
    localparam logic [5:0] POTHOLE_H [3] = '{12, 16, 20};
    localparam CAR_W = 5;
    localparam CAR_H = 5;
    localparam MAX_POTHOLES = 16;


    typedef struct packed {
        logic        active;
        logic        been_hit;
        logic [1:0]  size;
        logic [9:0]  x;
        logic [14:0] y;
    } pothole_t;

    typedef enum logic [1:0] {
        start_screen = 2'b00, 
        in_game = 2'b01, 
        lose_game = 2'b10,
        win_game = 2'b11
    } game_states;

endpackage

