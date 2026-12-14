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

//===========Sprites===========//

localparam int NUM_SPRITES = 2;
localparam int MAX_SPRITE_BYTES = 4377;
localparam int MAX_PALETTE_COLORS = 22;
localparam int CAR_SPRITE = 0;
localparam int POTHOLE_SPRITE = 1;

localparam logic [31:0] GLYPH_SIZE = 20;
localparam logic [31:0] GLYPH_PIXELS = GLYPH_SIZE * GLYPH_SIZE;

// Note: Directly reading this from combinational logic would make it not synthesize to ROM.
// Earlier we also tried casting this into a nicer type (array of glpyh_t, where glyph_t is a 2d
// array of pixels) but that also didn't synthesize to ROM nicely.
localparam logic [31:0] GLYPHS = 37;
logic glyph_data [0:GLYPHS*GLYPH_PIXELS-1];


// Returns the glyph ID for the given ascii character.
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

// This works the same way as glyph_pixel_t and lets us tell pipeline stage 2 what to pull from ROM.
typedef struct packed {
    logic hit;
    logic [12:0] addr;
} sprite_pixel_t;

localparam sprite_pixel_t NO_SPRITE = '0;


// logic [7:0] sprite_mem [0:MAX_SPRITE_BYTES-1];
logic [4:0] car_rom [0: (61*103)-1];
logic [1:0] pothole_rom [0: (45*40)-1];
// Indexed starting at 1 because color 0 is alpha.
color_t palette_mem [1:MAX_PALETTE_COLORS];

initial begin
    $readmemb("sprites/car.mem", car_rom);
    $readmemb("sprites/pothole.mem", pothole_rom);
    $readmemb("sprites/palette.mem", palette_mem);
end

// Glyph indices of each digit.
logic [5:0] health_digits [3];
logic [5:0] timer_digits [4];
// This is like a pipeline stage "-1" that we added because division takes too long to do in series
// with other things. We haven't accounted for the sync signals here, which means the first pixel of
// the next frame will have the wrong text values. This shouldn't be an issue in practice because we
// don't show text on the very first pixel.
always_ff @(posedge clk) begin
    health_digits[0] <= glyph("0") + 6'(health / 100);
    health_digits[1] <= glyph("0") + 6'((health / 10) % 10);
    health_digits[2] <= glyph("0") + 6'(health % 10);

    timer_digits[0] <= glyph("0") + 6'(minutes / 10);
    timer_digits[1] <= glyph("0") + 6'(minutes % 10);
    timer_digits[2] <= glyph("0") + 6'(seconds / 10);
    timer_digits[3] <= glyph("0") + 6'(seconds % 10);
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

// If we're under glyph `index` placed at (x,y), returns which pixel of it we're rendering, in
// `color`. Otherwise returns `prev`.
function automatic glyph_pixel_t place_glyph(
    input glyph_pixel_t prev,
    input color_t color,
    input logic [9:0] x,
    input logic [9:0] y,
    input logic [5:0] index
);
    if (
        pixel.x >= x && pixel.x < x + GLYPH_SIZE &&
        pixel.y >= y && pixel.y < y + GLYPH_SIZE
    )
        return '{
            hit: 1,
            glyph: index,
            dx: 5'(pixel.x - x),
            dy: 5'(pixel.y - y),
            color: color
        };
    return prev;
endfunction

// Returns which pixel of `sprite_index` we're currently rendering, if any.
// Used to lookup color IDs in the sprite ROMs.
function automatic sprite_pixel_t place_sprite(
    input point position,
    input int sprite_index
);
    logic [9:0] width = sprite_info[sprite_index].width;
    logic [9:0] height = sprite_info[sprite_index].height;
    // This is 11 bits instead of 10 so we can better handle negative values. dx and dy values above
    // or to the left will wrap around and be bigger than any possible width or height and thus
    // properly show as NO_SPRITE.
    logic [10:0] dx, dy;
    dx = 11'(pixel.x) - 11'(position.x);
    dy = 11'(pixel.y) - 11'(position.y);

    if (dx < width && dy < height)
        return '{hit: 1, addr: 13'(dy * width + dx)};
    return NO_SPRITE;
endfunction


//===========Menu===========//

function automatic color_t menu_background();
    return YELLOW;
endfunction


function automatic glyph_pixel_t menu_text();

    glyph_pixel_t text;

    text = NO_GLYPH;

    text = place_glyph(text, PINK, 270, 230, glyph("S"));
    text = place_glyph(text, PINK, 290, 230, glyph("T"));
    text = place_glyph(text, PINK, 310, 230, glyph("A"));
    text = place_glyph(text, PINK, 330, 230, glyph("R"));
    text = place_glyph(text, PINK, 350, 230, glyph("T"));

    return text;

endfunction


//===========Playing===========//

function automatic sprite_pixel_t render_car();

    point car_screen_pos;

    car_screen_pos = car_pos;
    car_screen_pos.y = game_params::CAR_Y;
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


// The pothole under the current pixel. Potholes shouldn't overlap, so we don't handle alpha here.
function automatic sprite_pixel_t playing_potholes();
    point pos;
    sprite_pixel_t sprite;

    playing_potholes = NO_SPRITE;
    for (int i = 0; i < POTHOLES; i++) begin
        pos.x = potholes[i].x;
        pos.y = potholes[i].y;
        sprite = place_sprite(pos, POTHOLE_SPRITE);
        if (potholes[i].active && sprite.hit)
            playing_potholes = sprite;
    end
endfunction

function automatic glyph_pixel_t playing_stats();
    glyph_pixel_t text;

    text = NO_GLYPH;

    text = place_glyph(text, BLACK, 490, 90, glyph("T"));
    text = place_glyph(text, BLACK, 505, 90, glyph("I"));
    text = place_glyph(text, BLACK, 515, 90, glyph("M"));
    text = place_glyph(text, BLACK, 530, 90, glyph("E"));
    text = place_glyph(text, BLACK, 545, 90, glyph(":"));

    // Minutes: tens digit
    text = place_glyph(text, BLACK, 490, 110,
                            timer_digits[0]);

    // Minutes: ones digit
    text = place_glyph(text, BLACK, 510, 110,
                            timer_digits[1]);

    // Colon
    text = place_glyph(text, BLACK, 530, 110,
                            glyph(":"));

    // Seconds: tens digit
    text = place_glyph(text, BLACK, 550, 110,
                            timer_digits[2]);

    // Seconds: ones digit
    text = place_glyph(text, BLACK, 570, 110,
                            timer_digits[3]);

    //HEALTH STATS
    text = place_glyph(text, RED, 480, 320, glyph("H"));
    text = place_glyph(text, RED, 495, 320, glyph("E"));
    text = place_glyph(text, RED, 510, 320, glyph("A"));
    text = place_glyph(text, RED, 525, 320, glyph("L"));
    text = place_glyph(text, RED, 540, 320, glyph("T"));
    text = place_glyph(text, RED, 555, 320, glyph("H"));
    text = place_glyph(text, RED, 570, 320, glyph(":"));
    text = place_glyph(text, RED,510, 350,
                            health_digits[0]);
    text = place_glyph(text, RED,530, 350,
                            health_digits[1]);
    text = place_glyph(text, RED,550, 350,
                            health_digits[2]);
    return text;
endfunction

// =========rankings===========//
function automatic glyph_pixel_t ranks(
    input glyph_pixel_t prev,
    input color_t color
);
    logic in_row, in_column;
    logic [2:0] row;
    logic [3:0] column;
    logic [9:0] row_y, column_x;
    logic [$bits(save_data.scores[0].score_time)-1:0] score;
    logic [5:0] glyph_idx;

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
        0: glyph_idx = glyph("1") + 6'(row);
        // char5_t: 0 is space and 1-26 is A-Z, which are also the glyph indices of A-Z.
        // TODO: Don't show spaces as colons.
        [1:6]: glyph_idx = 6'(save_data.scores[row].player_name[column-1]);
        8: glyph_idx = glyph("0") + 6'(score / 100);
        9: glyph_idx = glyph("0") + 6'((score / 10) % 10);
        default: glyph_idx = glyph("0") + 6'(score % 10);
    endcase
    // The loops above already found the cell, so this doesn't use place_glyph's bounds check.
    if (in_row && in_column && column != 7)
        return '{
            hit: 1,
            glyph: glyph_idx,
            dx: 5'(pixel.x - column_x),
            dy: 5'(pixel.y - row_y),
            color: color
        };
    return prev;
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
    text = place_glyph(text, WHITE,210,100,glyph("L"));
    text = place_glyph(text, WHITE,230,100,glyph("E"));
    text = place_glyph(text, WHITE,250,100,glyph("A"));
    text = place_glyph(text, WHITE,270,100,glyph("D"));
    text = place_glyph(text, WHITE,290,100,glyph("E"));
    text = place_glyph(text, WHITE,310,100,glyph("R"));
    text = place_glyph(text, WHITE,330,100,glyph("B"));
    text = place_glyph(text, WHITE,350,100,glyph("O"));
    text = place_glyph(text, WHITE,370,100,glyph("A"));
    text = place_glyph(text, WHITE,390,100,glyph("R"));
    text = place_glyph(text, WHITE,410,100,glyph("D"));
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
    text = place_glyph(text, WHITE, 230,100 , glyph("G"));
    text = place_glyph(text, WHITE, 250, 100, glyph("A"));
    text = place_glyph(text, WHITE, 270, 100, glyph("M"));
    text = place_glyph(text, WHITE, 290, 100, glyph("E"));
    // 20 pixel space inbetween words
    text = place_glyph(text, WHITE, 330, 100, glyph("O"));
    text = place_glyph(text, WHITE, 350, 100, glyph("V"));
    text = place_glyph(text, WHITE, 370, 100, glyph("E"));
    text = place_glyph(text, WHITE, 390, 100, glyph("R"));

    return text;
endfunction


//===========Main Logic===========//

// We've set this up as a three-stage rendering pipeline to try to minimize propagation delay. That
// also means that our pixel outputs would otherwise be three late, so we put sync/video signals
// through the pipeline as well so everything is delayed the same amount.

// 1. What sprites or text are we actually rendering? So we know what to look up from ROM.
// Looking up from ROM takes a while, so don't actually do it yet.
color_t scene;
glyph_pixel_t text;
sprite_pixel_t car;
sprite_pixel_t pothole;

always_comb begin
    scene = BLACK;
    text = NO_GLYPH;
    car = NO_SPRITE;
    pothole = NO_SPRITE;

    case (state)
        game_params::start_screen: begin
            scene = menu_background();
            text = menu_text();
        end

        game_params::in_game: begin
            scene = playing_background();
            text = playing_stats();
            car = render_car();
            pothole = playing_potholes();
        end

        game_params::win_game: begin
            scene = leaderboard_background();
            text = ranks(leaderboard_text(), YELLOW);
        end

        game_params::lose_game: begin
            scene = gameover_background();
            text = ranks(gameover_text(), ORANGE);
        end

        default: ;
    endcase
end

color_t selected_scene;
glyph_pixel_t selected_text;
sprite_pixel_t selected_car, selected_pothole;
logic selected_video;
logic hsync_q = '1, vsync_q = '1;

always_ff @(posedge clk) begin
    selected_scene <= scene;
    selected_text <= text;
    selected_car <= car;
    selected_pothole <= pothole;
    selected_video <= video;
    hsync_q <= hsync_in;
    vsync_q <= vsync_in;
end

// 2. Lookup palette numbers from ROM.
glyph_pixel_t rendered_text;
color_t rendered_scene;
logic in_text_mask, rendered_video, car_hit_q, pothole_hit_q;
logic hsync_qq = '1, vsync_qq = '1;
logic [4:0] car_index, pothole_index;

always_ff @(posedge clk) begin
    rendered_text <= selected_text;
    rendered_scene <= selected_scene;
    rendered_video <= selected_video;
    in_text_mask <= glyph_data[
        GLYPH_PIXELS * selected_text.glyph + selected_text.dy * GLYPH_SIZE + selected_text.dx
    ];
    car_index     <= car_rom[selected_car.addr];
    pothole_index <= 5'(pothole_rom[selected_pothole.addr]);
    car_hit_q     <= selected_car.hit;
    pothole_hit_q <= selected_pothole.hit;
    hsync_qq <= hsync_q;
    vsync_qq <= vsync_q;
end

// 3. Final video output - lookup which R/G/B data to actually show & perform alpha masking.
always_ff @(posedge clk) begin
    hsync <= hsync_qq;
    vsync <= vsync_qq;
    if (!rendered_video)
        rgb <= BLACK;
    // To show text color - must be inside text bounding box & inside the actual text shape too.
    else if (rendered_text.hit && in_text_mask)
        rgb <= rendered_text.color;
    // For these sprites, 0 is the alpha color.
    else if (car_hit_q && car_index != 0)
        rgb <= palette_mem[car_index];
    else if (pothole_hit_q && pothole_index != 0)
        rgb <= palette_mem[pothole_index];
    else
        rgb <= rendered_scene;
end

endmodule
