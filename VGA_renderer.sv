module VGA_render(
    input logic columns,
    input logic video,
    input logic car_x,
    input logic car_y,
    input logic pothole_x,
    input logic pothole_y,
    output logic [5:0] rgb
)

typedef enum logic [1:0] {
    Menu = 2'b00,
    Playing = 2'b01,
    Leaderboard = 2'b10,
    Gameover = 2'b11
} state_t;

