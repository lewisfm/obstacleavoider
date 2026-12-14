import savedata::*;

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
    input logic clk,
    input logic video,
    input logic hsync_in,
    input logic vsync_in,
    output logic hsync = '1,
    output logic vsync = '1,
    input logic [3:0] minutes,
    input logic [5:0] seconds,
    input logic [6:0] health,
    input point car_pos,
    input game_params::pothole_screen_t [POTHOLES-1:0] potholes,
    input savedata_t save_data,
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
localparam color_t DARK_GRAY   = 6'b010101;
localparam color_t ORANGE      = 6'b110100;

// Screen dimensions
localparam int CAR_SCREEN_Y = 200;

//===========Sprites===========//

localparam int NUM_SPRITES = 2;
localparam int MAX_SPRITE_BYTES = 4377;
localparam int MAX_PALETTE_COLORS = 22;
localparam int CAR_SPRITE = 0;
localparam int POTHOLE_SPRITE = 1;

localparam logic [31:0] GLYPH_SIZE = 20;
localparam logic [31:0] GLYPH_PIXELS = GLYPH_SIZE * GLYPH_SIZE;

// Note: Directly reading this from combinational logic would make it not synthesize to ROM.
localparam logic [31:0] GLYPHS = 37;
logic glyph_data [0:GLYPHS*GLYPH_PIXELS-1];


function automatic logic[5:0] glyph(logic [7:0] character);
    if (character == ":") return 0;
    else if (character >= "a" && character <= "z") return 6'(character - "a" + 1);
    else if (character >= "A" && character <= "Z") return 6'(character - "A" + 1);
    else if (character >= "0" && character <= "9") return 6'(character - "0" + 27);
    else return 0;
endfunction

`define load_glyph(filename, index) \
    $readmemb(filename, glyph_data, (index) * GLYPH_PIXELS, (index) * GLYPH_PIXELS + GLYPH_PIXELS - 1)

initial begin
    `load_glyph("sprites/Numbers/colon.mem", glyph(":"));
    `load_glyph("sprites/letters/A.mem", glyph("A"));
    `load_glyph("sprites/letters/B.mem", glyph("B"));
    `load_glyph("sprites/letters/C.mem", glyph("C"));
    `load_glyph("sprites/letters/D.mem", glyph("D"));
    `load_glyph("sprites/letters/E.mem", glyph("E"));
    `load_glyph("sprites/letters/F.mem", glyph("F"));
    `load_glyph("sprites/letters/G.mem", glyph("G"));
    `load_glyph("sprites/letters/H.mem", glyph("H"));
    `load_glyph("sprites/letters/I.mem", glyph("I"));
    `load_glyph("sprites/letters/J.mem", glyph("J"));
    `load_glyph("sprites/letters/K.mem", glyph("K"));
    `load_glyph("sprites/letters/L.mem", glyph("L"));
    `load_glyph("sprites/letters/M.mem", glyph("M"));
    `load_glyph("sprites/letters/N.mem", glyph("N"));
    `load_glyph("sprites/letters/O.mem", glyph("O"));
    `load_glyph("sprites/letters/P.mem", glyph("P"));
    `load_glyph("sprites/letters/Q.mem", glyph("Q"));
    `load_glyph("sprites/letters/R.mem", glyph("R"));
    `load_glyph("sprites/letters/S.mem", glyph("S"));
    `load_glyph("sprites/letters/T.mem", glyph("T"));
    `load_glyph("sprites/letters/U.mem", glyph("U"));
    `load_glyph("sprites/letters/V.mem", glyph("V"));
    `load_glyph("sprites/letters/W.mem", glyph("W"));
    `load_glyph("sprites/letters/X.mem", glyph("X"));
    `load_glyph("sprites/letters/Y.mem", glyph("Y"));
    `load_glyph("sprites/letters/Z.mem", glyph("Z"));
    `load_glyph("sprites/Numbers/0.mem", glyph("0"));
    `load_glyph("sprites/Numbers/1.mem", glyph("1"));
    `load_glyph("sprites/Numbers/2.mem", glyph("2"));
    `load_glyph("sprites/Numbers/3.mem", glyph("3"));
    `load_glyph("sprites/Numbers/4.mem", glyph("4"));
    `load_glyph("sprites/Numbers/5.mem", glyph("5"));
    `load_glyph("sprites/Numbers/6.mem", glyph("6"));
    `load_glyph("sprites/Numbers/7.mem", glyph("7"));
    `load_glyph("sprites/Numbers/8.mem", glyph("8"));
    `load_glyph("sprites/Numbers/9.mem", glyph("9"));
end


typedef struct packed {
    logic [9:0] width;           // Up to 1023 pixels
    logic [9:0] height;          // Up to 1023 pixels
    logic [31:0] sprite_start;   // Starting bit address
    logic [2:0] bits_per_pixel;  // 1–7 bits per pixel
    logic [15:0] palette_start;  // Starting palette index
} sprite_info_t;


localparam sprite_info_t car_sprite_info = '{
    width: 61,
    height: 103,
    sprite_start: 0,
    bits_per_pixel: 5,
    palette_start: 0
};

localparam sprite_info_t pothole_sprite_info = '{
    width: 45,
    height: 40,
    sprite_start: 31415,
    bits_per_pixel: 2,
    palette_start: 0
};

localparam sprite_info_t sprite_info [0:NUM_SPRITES-1] = '{
    car_sprite_info,
    pothole_sprite_info
};

typedef struct packed {
    logic hit;
    logic [12:0] addr;
} sprite_pixel_t;


// logic [7:0] sprite_mem [0:MAX_SPRITE_BYTES-1];
logic [4:0] car_rom [0: (61*103)-1];
logic [1:0] pothole_rom [0: (45*40)-1];
color_t palette_mem [0:MAX_PALETTE_COLORS-1];

initial begin
    $readmemb("sprites/car.mem", car_rom);
    $readmemb("sprites/pothole.mem", pothole_rom);
    $readmemb("sprites/palette.mem", palette_mem);
end


//==========Rendering Functions===========//

// The glyph we are currently rendering, if any.
typedef struct packed {
    // Are we rendering anything?
    logic hit;
    // The index of the glyph in "glyphs"
    logic [5:0] glyph;
    // What pixel of that glyph are we rendering?
    logic [4:0] dx;
    logic [4:0] dy;
    // What color is the glyph that we're rendering?
    color_t color;
} glyph_pixel_t;

localparam glyph_pixel_t NO_GLYPH = '0;

// If we're under `glyph` which is placed at (x,y), then returns a `glyph_pixel_t` corresponding
// to what pixel of the glyph we should be rendering. The color of the rendered glyph is `color`.
function automatic glyph_pixel_t place_glyph(
    input glyph_pixel_t prev,
    input color_t color,
    input logic [9:0] x,
    input logic [9:0] y,
    input logic [7:0] character
);

    if (
        pixel.x >= x & pixel.x < x + GLYPH_SIZE &&
        pixel.y >= y & pixel.y < y + GLYPH_SIZE
    ) begin
        place_glyph.hit = 1;
        place_glyph.glyph = glyph(character);
        place_glyph.dx = pixel.x - x;
        place_glyph.dy = pixel.y -y;
        place_glyph.color = color;
    end
    else
        place_glyph = prev;

endfunction

// Place a sprite on the screen
function automatic sprite_pixel_t place_sprite(
    input point position,
    // input sprite_pixel_t prev,
    input int sprite_index
);

    int width = int'(sprite_info[sprite_index].width);
    int height = int'(sprite_info[sprite_index].height);
    int sprite_x;
    int sprite_y;


    place_sprite = '0;

    if (
        int'(pixel.x) >= int'(position.x) &&
        int'(pixel.x) < int'(position.x) + width &&
        int'(pixel.y) >= int'(position.y) &&
        int'(pixel.y) < int'(position.y) + height
    ) begin

        sprite_x = int'(pixel.x) - int'(position.x);
        sprite_y = int'(pixel.y) - int'(position.y);

        place_sprite.hit = '1;
        place_sprite.addr = sprite_y * width + sprite_x;
    end
endfunction


//===========Menu===========//

function automatic color_t menu_background();
    return YELLOW;
endfunction


function automatic glyph_pixel_t menu_text();

    glyph_pixel_t text;

    text = NO_GLYPH;

    text = place_glyph(text, PINK, 270, 230, "S");
    text = place_glyph(text, PINK, 290, 230, "T");
    text = place_glyph(text, PINK, 310, 230, "A");
    text = place_glyph(text, PINK, 330, 230, "R");
    text = place_glyph(text, PINK, 350, 230, "T");

    return text;

endfunction


//===========Playing===========//

function automatic sprite_pixel_t render_car();

    point car_screen_pos;

    car_screen_pos = car_pos;
    car_screen_pos.y = CAR_SCREEN_Y;
    return place_sprite(
        car_screen_pos,
        CAR_SPRITE
    );

endfunction


function automatic color_t playing_background();

    int relative_y;

    if (pixel.x > 455)
        return color_t'(6'b111110); // Tan

    // Yellow lines, - to make the dashes go down, % 32 as a multiple of 2.
    relative_y = (int'(pixel.y) - int'(car_pos.y) + 1024) % 36;

    if (
        pixel.x >= 217 &&
        pixel.x < 223 &&
        relative_y < 20
    )
        return YELLOW;

    // Grass
    if (pixel.x > 440) begin
        return BLACK;
    end else if (pixel.x < 70 || pixel.x > 370) begin
        return color_t'(6'b101100); // Light green;
    end else if (pixel.x > 365 || pixel.x < 75) begin
        return BLACK;
    end else if (pixel.x < 80 || pixel.x > 360) begin
        return DARK_GRAY;
    end else begin
        return GRAY;
    end
endfunction


function automatic sprite_pixel_t playing_potholes();
    logic found;
    point pos;
    found = 0;
    pos = '0;
    logic active;
    logic greater_equalx;
    logic less_thanx;
    logic greater_equaly;
    logic less_thany;
    active = potholes[i].active;
    for (int i = 0; i < POTHOLES; i++) begin
        if (
            potholes[i].active &&
            pixel.x >= potholes[i].x &&
            pixel.x < potholes[i].x + pothole_sprite_info.width &&
            pixel.y >= potholes[i].y &&
            pixel.y < potholes[i].y + pothole_sprite_info.height
        ) begin
            found = 1;
            pos.x = potholes[i].x;
            pos.y = potholes[i].y;
        end
    end
    if (found)
        return place_sprite(pos, POTHOLE_SPRITE);
    else return '0;

endfunction


function automatic glyph_pixel_t playing_stats();
    glyph_pixel_t text;

    text = NO_GLYPH;

    text = place_glyph(text, BLACK, 490, 90, "T");
    text = place_glyph(text, BLACK, 505, 90, "I");
    text = place_glyph(text, BLACK, 515, 90, "M");
    text = place_glyph(text, BLACK, 530, 90, "E");
    text = place_glyph(text, BLACK, 545, 90, ":");

    // Minutes: tens digit
    text = place_glyph(text, BLACK, 490, 110,
                            "0" + minutes / 10);

    // Minutes: ones digit
    text = place_glyph(text, BLACK, 510, 110,
                            "0" + minutes % 10);

    // Colon
    text = place_glyph(text, BLACK, 530, 110,
                            ":");

    // Seconds: tens digit
    text = place_glyph(text, BLACK, 550, 110,
                            "0" + seconds / 10);

    // Seconds: ones digit
    text = place_glyph(text, BLACK, 570, 110,
                            "0" + seconds % 10);

    //HEALTH STATS
    text = place_glyph(text, RED, 480, 320, "H");
    text = place_glyph(text, RED, 495, 320, "E");
    text = place_glyph(text, RED, 510, 320, "A");
    text = place_glyph(text, RED, 525, 320, "L");
    text = place_glyph(text, RED, 540, 320, "T");
    text = place_glyph(text, RED, 555, 320, "H");
    text = place_glyph(text, RED, 570, 320, ":");
    text = place_glyph(text, RED,510, 350,
                            "0" + health / 100);
    text = place_glyph(text, RED,530, 350,
                            "0" + (health / 10) % 10);
    text = place_glyph(text, RED,550, 350,
                            "0" + health % 10);
    return text;
endfunction

// =========rankings===========//
function automatic glyph_pixel_t ranks(
    input glyph_pixel_t prev,
    input color_t color
);
    glyph_pixel_t text;
    logic in_row, in_column;
    logic [2:0] row;
    logic [3:0] column;
    logic [9:0] row_y, column_x;
    logic [$bits(save_data.scores[0].score_time)-1:0] score;
    logic[7:0] glyph_idx;

    text = prev;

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

    score = save_data.scores[row].score_time;

    case (column) inside
        0: glyph_idx = "1" + 8'(row);
        // char5_t: 0 is space, 1-26 is A-Z.
        // TODO: Don't show spaces as colons.
        [1:6]: glyph_idx = "A" - 1 + 8'(save_data.scores[row].player_name[column-1]);
        8: glyph_idx = "0" + 8'(score / 100);
        9: glyph_idx = "0" + 8'((score / 10) % 10);
        default: glyph_idx = "0" + 8'(score % 10);
    endcase
    if (in_row && in_column && column != 7)
        text = place_glyph(text, color, column_x, row_y, glyph_idx);
    return text;
endfunction


//===========Leaderboard===========//

function automatic color_t leaderboard_background();
    if (pixel.x < 160 || pixel.x > 480 || pixel.y < 80 || pixel.y > 400) begin
        return color_t'(6'b000111); // Middle blue
    end else begin
        return color_t'(6'b011011); // Light blue
    end
endfunction


function automatic glyph_pixel_t leaderboard_text();
    glyph_pixel_t text;
    text = NO_GLYPH;
    // leaderboard word
    text = place_glyph(text, WHITE,210,100,"L");
    text = place_glyph(text, WHITE,230,100,"E");
    text = place_glyph(text, WHITE,250,100,"A");
    text = place_glyph(text, WHITE,270,100,"D");
    text = place_glyph(text, WHITE,290,100,"E");
    text = place_glyph(text, WHITE,310,100,"R");
    text = place_glyph(text, WHITE,330,100,"B");
    text = place_glyph(text, WHITE,350,100,"O");
    text = place_glyph(text, WHITE,370,100,"A");
    text = place_glyph(text, WHITE,390,100,"R");
    text = place_glyph(text, WHITE,410,100,"D");
    return text;
endfunction
//===========Gameover===========//

function automatic color_t gameover_background();
    if (pixel.x < 160 || pixel.x > 480 || pixel.y < 80 || pixel.y > 400) begin
        return RED;
    end else begin
        return color_t'(6'b100000); // Dark red
    end
endfunction

function automatic glyph_pixel_t gameover_text();
    glyph_pixel_t text;
    text = NO_GLYPH;

    // game over
    text = place_glyph(text, WHITE, 230,100 , "G");
    text = place_glyph(text, WHITE, 250, 100, "A");
    text = place_glyph(text, WHITE, 270, 100, "M");
    text = place_glyph(text, WHITE, 290, 100, "E");
    // 20 pixel space inbetween words
    text = place_glyph(text, WHITE, 330, 100, "O");
    text = place_glyph(text, WHITE, 350, 100, "V");
    text = place_glyph(text, WHITE, 370, 100, "E");
    text = place_glyph(text, WHITE, 390, 100, "R");

    return text;
endfunction


//===========Main Logic===========//

color_t scene;
glyph_pixel_t text;
sprite_pixel_t car;
sprite_pixel_t pothole;

// Figure out scene color and which character that we're rendering, if any.
always_comb begin
    text = NO_GLYPH;

    case (state)
        game_params::start_screen: begin
            scene = menu_background();
            car = '0;
            pothole = '0;
            text = menu_text();
        end

        game_params::in_game: begin
            scene = playing_background();
            car = render_car();
            pothole = playing_potholes();
            text = playing_stats();
        end

        game_params::win_game: begin
            scene = leaderboard_background();
            car = '0;
            pothole = '0;
            text = leaderboard_text();
        end

        game_params::lose_game: begin
            scene = gameover_background();
            car = '0;
            pothole = '0;
            text = gameover_text();
        end

        default:
            scene = BLACK;
    endcase

    if (state == game_params::win_game || state == game_params::lose_game)
        text = ranks(text, state == game_params ::lose_game ? ORANGE : YELLOW);
end

// Sequential renderer - pulls glyph data from ROM if needed.
glyph_pixel_t rendered_text;
color_t rendered_scene;
logic in_text_mask, rendered_video, car_hit_q, pothole_hit_q;
logic [4:0] car_index, pothole_index;

always_ff @(posedge clk) begin
    rendered_text <= text;
    rendered_scene <= scene;
    rendered_video <= video;
    in_text_mask <= glyph_data[GLYPH_PIXELS * text.glyph + text.dy * GLYPH_SIZE + text.dx];
    car_index     <= car_rom[car.addr];
    pothole_index <= 5'(pothole_rom[pothole.addr]);
    car_hit_q     <= car.hit;
    pothole_hit_q <= pothole.hit;
    // These are delayed by a cycle to match the pixel we're actually showing.
    // (The renderer outputs pixels one cycle late, so we have to tell the display about it one
    // cycle late.)
    hsync <= hsync_in;
    vsync <= vsync_in;
end

// Final video output - use glyph data and rendered pixel to decide what to show.
logic [5:0] rgb_next;
always_comb begin
    if (!rendered_video)
        rgb_next = BLACK;
    // To show text color - must be inside text bounding box & inside the actual text shape too.
    else if (rendered_text.hit && in_text_mask)
        rgb_next = rendered_text.color;
    // For these sprites, 0 is the alpha color.
    else if (car_hit_q && car_index != 0)
        rgb_next = palette_mem[car_index - 1];
    else if (pothole_hit_q && pothole_index != 0)
        rgb_next = palette_mem[pothole_index - 1];
    else
        rgb_next = rendered_scene;
end
always_ff @(posedge clk) begin
    rgb <= rgb_next;
end

endmodule
