module VGA_render(
    input logic columns,
    input logic video,
    input logic car_x,
    input logic car_y,
    input logic pothole_x,
    input logic pothole_y,
    output logic [5:0] rgb
)
 localparam [5:0] BLACK = 6'b000000;
 localparam [5:0] WHITE = 6'b111111;
 localparam [5:0] RED = 6'b110000;
 localparam [5:0] DARK_GREEN = 6'b001000;
 localparam [5:0] GREEN = 6'b001100;
 localparam [5:0] LIGHT_GREEN = 6'b011100;
 localparam [5:0] DIRTY_GREEN = 6'b011000;
 localparam [5:0] BLUE = 6'b000011;
 localparam [5:0] YELLOW = 6'b111100;
 localparam [5:0] BROWN = 6'b100100;
 localparam [5:0] GRAY = 6'b101010;

typedef enum logic [1:0] {
    Menu = 2'b00,
    Playing = 2'b01,
    Leaderboard = 2'b10,
    Gameover = 2'b11
} state_t;

if (state_t == Gameover) begin 
