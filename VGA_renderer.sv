
typedef logic [7:0] savedata_t;

//===========Data Types===========//

typedef struct packed {
    logic [9:0] x;
    logic [9:0] y;
} point;

typedef enum logic [1:0] {
    Menu        = 2'b00,
    Playing     = 2'b01,
    Leaderboard = 2'b10,
    Gameover    = 2'b11
} state_t;

typedef logic [5:0] color_t;


//==========VGA Renderer Module===========//

module VGA_render(
    input logic columns,
    input logic video,
    input point car_pos,
    input point [2:0] pothole_pos,
    input savedata_t savedata,
    input point pixel,
    input state_t state,
    output logic [5:0] rgb
<<<<<<< HEAD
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
=======
);
>>>>>>> d1762092b6e7bbc45c101c3a0dd4932130d19223


<<<<<<< HEAD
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
=======
//===========Local Variables===========//

// Colors
localparam color_t WHITE       = 6'b111111;
localparam color_t RED         = 6'b110000;
localparam color_t DARK_GREEN  = 6'b001000;
localparam color_t GREEN       = 6'b001100;
localparam color_t BLACK       = 6'b000000;
localparam color_t LIGHT_GREEN = 6'b011100;
localparam color_t DIRTY_GREEN = 6'b011000;
localparam color_t BLUE        = 6'b000011;
localparam color_t YELLOW      = 6'b111100;
localparam color_t BROWN       = 6'b100100;
localparam color_t GRAY        = 6'b101010;
localparam color_t PINK        = 6'b110011;

// Screen dimensions
localparam int SCREEN_WIDTH  = 480;
localparam int SCREEN_HEIGHT = 640;


//===========Sprites===========//

localparam int MAX_SPRITE_PIXELS = 12800;
localparam int MAX_PALETTE_COLORS = 7;

// Letter sprites
logic sprite_A [0:399];
logic sprite_B [0:399];
logic sprite_C [0:399];

initial begin
    $readmemb("sprites/letters/A.mem", sprite_A);
    $readmemb("sprites/letters/B.mem", sprite_B);
    $readmemb("sprites/letters/C.mem", sprite_C);
end

// Car sprite
localparam int CAR_WIDTH  = 80;
localparam int CAR_HEIGHT = 160;

logic [2:0] car_sprite [0:MAX_SPRITE_PIXELS-1];
color_t car_palette [0:MAX_PALETTE_COLORS-1];

initial begin
    $readmemb("sprites/car.mem", car_sprite);
    $readmemb("sprites/car.pal", car_palette);
end


//==========Rendering Functions===========//

// Render a letter
function automatic color_t render_letter(
    input color_t prev_color,
    input color_t text_color,
    input logic [9:0] x,
    input logic [9:0] y,
    input logic sprite [0:399]
);

    int sprite_x;
    int sprite_y;
    int sprite_index;

    if (
        pixel.x >= x && pixel.x < x + 20 &&
        pixel.y >= y && pixel.y < y + 20
    ) begin

        sprite_x = int'(pixel.x) - int'(x);
        sprite_y = int'(pixel.y) - int'(y);

        sprite_index = sprite_y * 20 + sprite_x;

        if (sprite[sprite_index])
            return text_color;
    end

    return prev_color;

endfunction


// Place a sprite on the screen
function automatic color_t place_sprite(
    input point position,
    input int width,
    input int height,
    input color_t prev_color,
    input logic [2:0] sprite [0:MAX_SPRITE_PIXELS-1],
    input color_t palette [0:MAX_PALETTE_COLORS-1]
);

    int sprite_x;
    int sprite_y;
    int sprite_index;

    logic [2:0] color_index;

    place_sprite = prev_color;

    if (
        int'(pixel.x) >= int'(position.x) &&
        int'(pixel.x) < int'(position.x) + width &&
        int'(pixel.y) >= int'(position.y) &&
        int'(pixel.y) < int'(position.y) + height
    ) begin

        sprite_x = int'(pixel.x) - int'(position.x);
        sprite_y = int'(pixel.y) - int'(position.y);

        sprite_index = sprite_y * width + sprite_x;

        if (sprite_index >= 0 && sprite_index < MAX_SPRITE_PIXELS) begin

            color_index = sprite[sprite_index];

            if (color_index != 0)
                place_sprite = palette[color_index - 1'b1];

        end
    end

endfunction


//===========Menu===========//

function automatic color_t render_menu();

    color_t color;

    color = menu_background();
    color = menu_text(color);

    return color;

endfunction


function automatic color_t menu_background();
    return YELLOW;
endfunction


function automatic color_t menu_text(input color_t prev_color);

    color_t color;

    color = prev_color;

    color = render_letter(color, PINK, 100, 100, sprite_A);
    color = render_letter(color, PINK, 120, 100, sprite_B);
    color = render_letter(color, PINK, 140, 100, sprite_C);

    return color;

endfunction


//===========Playing===========//

function automatic color_t render_playing();

    color_t color;

    color = playing_background();
    color = playing_potholes(color);

    // Place car over background and potholes.
    color = place_sprite(
        car_pos,
        CAR_WIDTH,
        CAR_HEIGHT,
        color,
        car_sprite,
        car_palette
    );

    color = playing_stats(color);

    return color;

endfunction


function automatic color_t playing_background();

    if (pixel.x < 100 || pixel.x > 380)
        return GREEN;
    else
        return GRAY;

endfunction


function automatic color_t playing_potholes(input color_t prev_color);

    for (int i = 0; i < 3; i++) begin

        if (
            pixel.x >= pothole_pos[i].x &&
            pixel.x < pothole_pos[i].x + 20 &&
            pixel.y >= pothole_pos[i].y &&
            pixel.y < pothole_pos[i].y + 20
        ) begin
            return BROWN;
        end

    end

    return prev_color;

endfunction


function automatic color_t playing_stats(input color_t prev_color);

    if (pixel.y > 500)
        return BLACK;

    return prev_color;

endfunction


//===========Leaderboard===========//

function automatic color_t render_leaderboard();

    color_t color;

    color = leaderboard_background();
    color = leaderboard_text(color);

    return color;

endfunction


function automatic color_t leaderboard_background();
    return BLUE;
endfunction


function automatic color_t leaderboard_text(input color_t prev_color);
    return prev_color;
endfunction


//===========Gameover===========//

function automatic color_t render_gameover();

    color_t color;

    color = gameover_background();
    color = gameover_text(color);

    return color;

endfunction


function automatic color_t gameover_background();
    return RED;
endfunction


function automatic color_t gameover_text(input color_t prev_color);
    return prev_color;
endfunction


//===========Main Logic===========//

always_comb begin

    case (state)

        Menu:
            rgb = render_menu();

        Playing:
            rgb = render_playing();

        Leaderboard:
            rgb = render_leaderboard();

        Gameover:
            rgb = render_gameover();

        default:
            rgb = BLACK;

    endcase

end

endmodule

/*
TODO:
    - currently place_sprite uses a max sprite size of 12800 pixels (not optimal)
        - This is because verilog does not allow dynamic array sizes
    - possbility: Store all sprites in a single array and store offsets for each sprite
        - would need to consider same/different color palettes.
*/
>>>>>>> d1762092b6e7bbc45c101c3a0dd4932130d19223
