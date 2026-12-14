//===========Data Types===========//

typedef struct packed {
    logic [9:0] x;
    logic [9:0] y;
} point;

typedef logic [5:0] color_t;


//==========VGA Renderer Module===========//

module VGA_render #(
    parameter POTHOLES
) (
    input logic video,
    input logic [3:0] minutes,
    input logic [5:0] seconds,
    input logic [6:0] health,
    input point car_pos,
    input game_params::pothole_screen_t [POTHOLES-1:0] potholes,
    input savedata::savedata_t savedata,
    input point pixel,
    input game_params::game_states state,
    output logic [5:0] rgb
);
//===========Local Variables===========//

// Colors
localparam color_t WHITE       = 6'b111111;
localparam color_t RED         = 6'b110000;
localparam color_t DARK_GREEN  = 6'b001000;
localparam color_t BLACK       = 6'b000000;
localparam color_t LIGHT_GREEN = 6'b011100;
localparam color_t BLUE        = 6'b000011;
localparam color_t YELLOW      = 6'b111100;
localparam color_t BROWN       = 6'b100100;
localparam color_t GRAY        = 6'b101010;
localparam color_t PINK        = 6'b110011;

// Screen dimensions
localparam int CAR_SCREEN_Y = 200;

//===========Sprites===========//

localparam int MAX_SPRITE_PIXELS = 12800;
localparam int MAX_PALETTE_COLORS = 7;

// 20x20 1-bit glyphs, stored back to back in one array: colon, A-Z, then 0-9.
// yosys-slang can't copy between memories in an initial block, so each file is
// loaded directly into its slot with $readmemb's address range.
localparam int GLYPH_SIZE = 20;
localparam int GLYPH_PIXELS = GLYPH_SIZE * GLYPH_SIZE;
localparam int GLYPH_COLON = 0;
localparam int GLYPH_DIGIT_0 = 27;
localparam int GLYPHS = GLYPH_DIGIT_0 + 10;

logic glyphs [0:GLYPHS*GLYPH_PIXELS-1];

`define load_glyph(filename, index) \
    $readmemb(filename, glyphs, (index) * GLYPH_PIXELS, (index) * GLYPH_PIXELS + GLYPH_PIXELS - 1)

initial begin
    `load_glyph("sprites/Numbers/colon.mem", GLYPH_COLON);
    `load_glyph("sprites/letters/A.mem", 1);
    `load_glyph("sprites/letters/B.mem", 2);
    `load_glyph("sprites/letters/C.mem", 3);
    `load_glyph("sprites/letters/D.mem", 4);
    `load_glyph("sprites/letters/E.mem", 5);
    `load_glyph("sprites/letters/F.mem", 6);
    `load_glyph("sprites/letters/G.mem", 7);
    `load_glyph("sprites/letters/H.mem", 8);
    `load_glyph("sprites/letters/I.mem", 9);
    `load_glyph("sprites/letters/J.mem", 10);
    `load_glyph("sprites/letters/K.mem", 11);
    `load_glyph("sprites/letters/L.mem", 12);
    `load_glyph("sprites/letters/M.mem", 13);
    `load_glyph("sprites/letters/N.mem", 14);
    `load_glyph("sprites/letters/O.mem", 15);
    `load_glyph("sprites/letters/P.mem", 16);
    `load_glyph("sprites/letters/Q.mem", 17);
    `load_glyph("sprites/letters/R.mem", 18);
    `load_glyph("sprites/letters/S.mem", 19);
    `load_glyph("sprites/letters/T.mem", 20);
    `load_glyph("sprites/letters/U.mem", 21);
    `load_glyph("sprites/letters/V.mem", 22);
    `load_glyph("sprites/letters/W.mem", 23);
    `load_glyph("sprites/letters/X.mem", 24);
    `load_glyph("sprites/letters/Y.mem", 25);
    `load_glyph("sprites/letters/Z.mem", 26);
    `load_glyph("sprites/Numbers/0.mem", GLYPH_DIGIT_0 + 0);
    `load_glyph("sprites/Numbers/1.mem", GLYPH_DIGIT_0 + 1);
    `load_glyph("sprites/Numbers/2.mem", GLYPH_DIGIT_0 + 2);
    `load_glyph("sprites/Numbers/3.mem", GLYPH_DIGIT_0 + 3);
    `load_glyph("sprites/Numbers/4.mem", GLYPH_DIGIT_0 + 4);
    `load_glyph("sprites/Numbers/5.mem", GLYPH_DIGIT_0 + 5);
    `load_glyph("sprites/Numbers/6.mem", GLYPH_DIGIT_0 + 6);
    `load_glyph("sprites/Numbers/7.mem", GLYPH_DIGIT_0 + 7);
    `load_glyph("sprites/Numbers/8.mem", GLYPH_DIGIT_0 + 8);
    `load_glyph("sprites/Numbers/9.mem", GLYPH_DIGIT_0 + 9);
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

// The glyph cell under the current pixel, if any. Text functions only select
// the cell, and the main logic reads `glyphs` once with the result. Reading the
// ROM in every call instead lets yosys's `share` pass merge the reads into one
// port whose address depends on its own output, a combinational loop.
typedef struct packed {
    logic hit;
    logic [5:0] glyph;
    logic [4:0] dx;
    logic [4:0] dy;
    color_t color;
} glyph_pixel_t;

localparam glyph_pixel_t NO_GLYPH = '0;

// Select glyph `glyph` at (x, y) if the pixel is inside it. Glyph cells don't
// overlap, so at most one call in a chain matches.
function automatic glyph_pixel_t place_glyph(
    input glyph_pixel_t prev,
    input color_t color,
    input logic [9:0] x,
    input logic [9:0] y,
    input int glyph
);

    if (
        pixel.x >= x & pixel.x < x + GLYPH_SIZE &&
        pixel.y >= y & pixel.y < y + GLYPH_SIZE
    ) begin
        place_glyph.hit = 1;
        place_glyph.glyph = glyph;
        place_glyph.dx = pixel.x - x;
        place_glyph.dy = pixel.y -y;
        place_glyph.color = color;
    end
    else
        place_glyph = prev;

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

function automatic color_t menu_background();
    return YELLOW;
endfunction


function automatic glyph_pixel_t menu_text();

    glyph_pixel_t text;

    text = NO_GLYPH;

    text = place_glyph(text, PINK, 270, 230, 19);
    text = place_glyph(text, PINK, 290, 230, 20);
    text = place_glyph(text, PINK, 310, 230, 1);
    text = place_glyph(text, PINK, 330, 230, 18);
    text = place_glyph(text, PINK, 350, 230, 20);

    return text;

endfunction


//===========Playing===========//

function automatic color_t render_playing();

    point car_screen_pos;

    color_t color;

    color = playing_background();
    color = playing_potholes(color);

    // Place car over background and potholes.

    car_screen_pos = car_pos;
    car_screen_pos.y = CAR_SCREEN_Y;
    color = place_sprite(
        car_screen_pos,
        CAR_WIDTH,
        CAR_HEIGHT,
        color,
        car_sprite,
        car_palette
    );

    return color;

endfunction


function automatic color_t playing_background();

    int relative_y;

    if (pixel.x > 440)
        return BLACK;

    // Yellow lines, - to make the dashes go down, % 32 as a multiple of 2.
    relative_y = (int'(pixel.y) - int'(car_pos.y) + 1024) % 32;

    if (
        pixel.x >= 238 &&
        pixel.x < 242 &&
        relative_y < 20
    )
        return YELLOW;

    // Grass
    if (pixel.x < 100 || pixel.x > 380) begin

        if ((pixel.y / 4) % 2 == 1)
            return DARK_GREEN;
        else 
            return LIGHT_GREEN;
    end
    // Road
    return GRAY;
endfunction


function automatic color_t playing_potholes(input color_t prev_color);
    import game_params::*;

    for (int i = 0; i < POTHOLES; i++) begin

        if (
            potholes[i].active &&
            pixel.x >= potholes[i].x &&
            pixel.x < potholes[i].x + ((potholes[i].size == 0) ? POTHOLE_W0 : (potholes[i].size == 1) ? POTHOLE_W1 : POTHOLE_W2) &&
            pixel.y >= potholes[i].y &&
            pixel.y < potholes[i].y + ((potholes[i].size == 0) ? POTHOLE_H0 : (potholes[i].size == 1) ? POTHOLE_H1 : POTHOLE_H2)
        ) begin
            return BROWN;
        end

    end

    return prev_color;

endfunction


function automatic glyph_pixel_t playing_stats();
    glyph_pixel_t text;

    text = NO_GLYPH;

    // Minutes: tens digit
    text = place_glyph(text, WHITE, 490, 110,
                            27 + minutes / 10);

    // Minutes: ones digit
    text = place_glyph(text, WHITE, 510, 110,
                            27 + minutes % 10);

    // Colon
    text = place_glyph(text, WHITE, 530, 110,
                            GLYPH_COLON);

    // Seconds: tens digit
    text = place_glyph(text, WHITE, 550, 110,
                            GLYPH_DIGIT_0 + seconds / 10);

    // Seconds: ones digit
    text = place_glyph(text, WHITE, 570, 110,
                            GLYPH_DIGIT_0 + seconds % 10);
    
    //HEALTH STATS
    text = place_glyph(text, LIGHT_GREEN,510, 350,
                            GLYPH_DIGIT_0 + health / 100);
    text = place_glyph(text, LIGHT_GREEN,530, 350,
                            GLYPH_DIGIT_0 + (health / 10) % 10);
    text = place_glyph(text, LIGHT_GREEN,550, 350,
                            GLYPH_DIGIT_0+ health % 10);
    return text;
endfunction


//===========Leaderboard===========//

function automatic color_t leaderboard_background();
    return BLUE;
endfunction


function automatic glyph_pixel_t leaderboard_text();
    glyph_pixel_t text;
    logic in_row, in_column;
    logic [2:0] row;
    logic [3:0] column;
    logic [9:0] row_y, column_x;
    logic [$bits(savedata.scores[0].score_time)-1:0] score;
    int glyphs;
    text = NO_GLYPH;
    // leaderboard word
    text = place_glyph(text, YELLOW,210,100,12);
    text = place_glyph(text, YELLOW,230,100,5);
    text = place_glyph(text, YELLOW,250,100,1);
    text = place_glyph(text, YELLOW,270,100,4);
    text = place_glyph(text, YELLOW,290,100,5);
    text = place_glyph(text, YELLOW,310,100,18);
    text = place_glyph(text, YELLOW,330,100,2);
    text = place_glyph(text, YELLOW,350,100,15);
    text = place_glyph(text, YELLOW,370,100,1);
    text = place_glyph(text, YELLOW,390,100,18);
    text = place_glyph(text, YELLOW,410,100,4);

    // rankings 
    
    in_row = 0; row = 0; row_y = 0;
    for (int i = 0; i < 5; i++) begin
        if (pixel.y >= 160 + i*50 && pixel.y < 180 + i*50) begin
            in_row = 1; row = i; row_y = 160 + i*50;
        end
    end
    in_column = 0; column = 0; column_x = 0;
    for (int j = 0; j < 11; j++) begin
        if (pixel.x >= 200 + j*20 && pixel.x < 220 + j*20) begin
            in_column = 1; column = j; column_x = 200 + j*20;
        end
    end
    score = savedata.scores[row].score_time;

    case (column)
        0: glyphs = GLYPH_DIGIT_0 + 1 + row;
        1: glyphs = savedata.scores[row].player_name[column-1];
        2: glyphs = savedata.scores[row].player_name[column-1];
        3: glyphs = savedata.scores[row].player_name[column-1];
        4: glyphs = savedata.scores[row].player_name[column-1];
        5: glyphs = savedata.scores[row].player_name[column-1];
        6: glyphs = savedata.scores[row].player_name[column-1];
        8: glyphs = GLYPH_DIGIT_0 + score / 100;
        9: glyphs = GLYPH_DIGIT_0 + (score / 10) % 10;
        default: glyphs = GLYPH_DIGIT_0 + score & 10;
    endcase
    if (in_row && in_column && column != 7)
        text = place_glyph(text, YELLOW, column_x, row_y, glyphs);
    return text;
endfunction
//===========Gameover===========//

function automatic color_t gameover_background();
    return RED;
endfunction


function automatic glyph_pixel_t gameover_text();
    glyph_pixel_t text;
    logic in_row, in_column;
    logic [2:0] row;
    logic [3:0] column;
    logic [9:0] row_y, column_x;
    logic [$bits(savedata.scores[0].score_time)-1:0] score;
    int glyphs;

    text = NO_GLYPH;
    // game over
    text = place_glyph(text, BLACK, 230,100 , 7);
    text = place_glyph(text, BLACK, 250, 100, 1);
    text = place_glyph(text, BLACK, 270, 100, 13);
    text = place_glyph(text, BLACK, 290, 100, 5);
    // 20 pixel space inbetween words
    text = place_glyph(text, BLACK, 330, 100, 15);
    text = place_glyph(text, BLACK, 350, 100, 22);
    text = place_glyph(text, BLACK, 370, 100, 5);
    text = place_glyph(text, BLACK, 390, 100, 18);
    
    in_row = 0; row = 0; row_y = 0;
    for (int i = 0; i < 5; i++) begin
        if (pixel.y >= 160 + i*50 && pixel.y < 180 + i*50) begin
            in_row = 1; row = i; row_y = 160 + i*50;
        end
    end
    in_column = 0; column = 0; column_x = 0;
    for (int j = 0; j < 11; j++) begin
        if (pixel.x >= 200 + j*20 && pixel.x < 220 + j*20) begin
            in_column = 1; column = j; column_x = 200 + j*20;
        end
    end
    score = savedata.scores[row].score_time;

    case (column)
        0: glyphs = GLYPH_DIGIT_0 + 1 + row;
        1: glyphs = savedata.scores[row].player_name[column-1];
        2: glyphs = savedata.scores[row].player_name[column-1];
        3: glyphs = savedata.scores[row].player_name[column-1];
        4: glyphs = savedata.scores[row].player_name[column-1];
        5: glyphs = savedata.scores[row].player_name[column-1];
        6: glyphs = savedata.scores[row].player_name[column-1];
        8: glyphs = GLYPH_DIGIT_0 + score / 100;
        9: glyphs = GLYPH_DIGIT_0 + (score / 10) % 10;
        default: glyphs = GLYPH_DIGIT_0 + score & 10;
    endcase
    if (in_row && in_column && column != 7)
        text = place_glyph(text, BLACK, column_x, row_y, glyphs);
    return text;
endfunction


//===========Main Logic===========//

always_comb begin
    color_t scene;
    glyph_pixel_t text;

    text = NO_GLYPH;

    case (state)
        game_params::start_screen: begin
            scene = menu_background();
            text = menu_text();
        end

        game_params::in_game: begin
            scene = render_playing();
            text = playing_stats();
        end

        game_params::win_game: begin
            scene = leaderboard_background();
            text = leaderboard_text();
        end

        game_params::lose_game: begin
            scene = gameover_background();
            text = gameover_text();
        end

        default:
            scene = BLACK;
    endcase

    if (!video)
        rgb = BLACK;
    else if (text.hit && glyphs[text.glyph * GLYPH_PIXELS + text.dy * GLYPH_SIZE +text.dx])
        rgb = text.color;
    else
        rgb = scene;
end

endmodule

/*
TODO:
    - currently place_sprite uses a max sprite size of 12800 pixels (not optimal)
        - This is because verilog does not allow dynamic array sizes
    - possbility: Store all sprites in a single array and store offsets for each sprite
        - would need to consider same/different color palettes.
*/
