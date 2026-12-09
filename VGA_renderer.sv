module VGA_render(
    input logic columns,
    input logic video,
    input logic car_x,
    input logic car_y,
    input logic pothole_x,
    input logic pothole_y,
    output logic [5:0] rgb
)
logic[7:0] font[0:127][0:7];
initial $readmemh("font.mem", font);
typedef logic [7:0] row_t;
typedef row_t [7:0] character_t;
typedef character_t [0:35] font_t;

font_t my_font;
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
    case(character_t)
        1
        2
        3
        4
        5
        6
        7
        8
        9
        10
        11
        12
        13
        14
        15
        16
        17
        18
        19
        20
        21
        22
        23
        24
        25
        26
        27
        28
        29
        30
        31
        32
        33
        34
        35
        36
        default: 
//