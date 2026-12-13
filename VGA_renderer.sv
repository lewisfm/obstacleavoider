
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
    input logic [3:0] minutes,
    input logic [5:0] seconds,
    input point car_pos,
    input point [2:0] pothole_pos,
    input savedata_t savedata,
    input point pixel,
    input state_t state,
    output logic [5:0] rgb
);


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
localparam int SCREEN_WIDTH  = 640;
localparam int SCREEN_HEIGHT = 480;
localparam int CAR_SCREEN_Y = 380;


//===========Sprites===========//

localparam int MAX_SPRITE_PIXELS = 12800;
localparam int MAX_PALETTE_COLORS = 7;

// letter array
logic letter [0:26][0:399];
// number array
logic number [0:9][0:399];

logic temp_letter [0:399];
logic temp_number [0:399];


task automatic load_letter(
    input string filename,
    input int index
);
    $readmemb(filename, temp_letter);

    for (int i = 0; i < 400; i++)
        letter[index][i] = temp_letter[i];
endtask

task automatic load_number(
    input string filename,
    input int index
);
    $readmemb(filename, temp_number);

    for (int i = 0; i < 400; i++)
        number[index][i] = temp_number[i];
endtask


initial begin
    load_letter("sprites/letters/A.mem", 1);
    load_letter("sprites/letters/B.mem", 2);
    load_letter("sprites/letters/C.mem", 3);
    load_letter("sprites/letters/D.mem", 4);
    load_letter("sprites/letters/E.mem", 5);
    load_letter("sprites/letters/F.mem", 6);
    load_letter("sprites/letters/G.mem", 7);
    load_letter("sprites/letters/H.mem", 8);
    load_letter("sprites/letters/I.mem", 9);
    load_letter("sprites/letters/J.mem", 10);
    load_letter("sprites/letters/K.mem", 11);
    load_letter("sprites/letters/L.mem", 12);
    load_letter("sprites/letters/M.mem", 13);
    load_letter("sprites/letters/N.mem", 14);
    load_letter("sprites/letters/O.mem", 15);
    load_letter("sprites/letters/P.mem", 16);
    load_letter("sprites/letters/Q.mem", 17);
    load_letter("sprites/letters/R.mem", 18);
    load_letter("sprites/letters/S.mem", 19);
    load_letter("sprites/letters/T.mem", 20);
    load_letter("sprites/letters/U.mem", 21);
    load_letter("sprites/letters/V.mem", 22);
    load_letter("sprites/letters/W.mem", 23);
    load_letter("sprites/letters/X.mem", 24);
    load_letter("sprites/letters/Y.mem", 25);
    load_letter("sprites/letters/Z.mem", 26);
    load_number("sprites/Numbers/colon.mem", 0);
    load_number("sprites/Numbers/0.mem", 0);
    load_number("sprites/Numbers/1.mem", 1);
    load_number("sprites/Numbers/2.mem", 2);
    load_number("sprites/Numbers/3.mem", 3);
    load_number("sprites/Numbers/4.mem", 4);
    load_number("sprites/Numbers/5.mem", 5);
    load_number("sprites/Numbers/6.mem", 6);
    load_number("sprites/Numbers/7.mem", 7);
    load_number("sprites/Numbers/8.mem", 8);
    load_number("sprites/Numbers/9.mem", 9);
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

    color = render_letter(color, PINK, 270, 460, letter[19]);
    color = render_letter(color, PINK, 290, 460, letter[20]);
    color = render_letter(color, PINK, 310, 460, letter[1]);
    color = render_letter(color, PINK, 330, 460, letter[18]);
    color = render_letter(color, PINK, 350, 460, letter[20]);

    return color;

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

    color = playing_stats(color);

    return color;

endfunction


function automatic color_t playing_background();

    int relative_y;

    if (pixel.x > 440)
        return BLACK;

    // Yellow lines
    relative_y = (int'(pixel.y) + int'(car_pos.y)) % 40;

    if (
        pixel.x >= 238 &&
        pixel.x < 242 &&
        relative_y < 20
    )
        return YELLOW;

    // Grass
    if (pixel.x < 100 || pixel.x > 380) begin

        if ((pixel.y / 4) % 2 == 1)
            return GREEN;
        else
            return DIRTY_GREEN;

    end

    // Road
    return GRAY;

endfunction


function automatic color_t playing_potholes(input color_t prev_color);

    for (int i = 0; i < 3; i++) begin

        if (
            pixel.x >= pothole_pos[i].x &&
            pixel.x < pothole_pos[i].x + 30 &&
            pixel.y >= pothole_pos[i].y &&
            pixel.y < pothole_pos[i].y + 30
        ) begin
            return BROWN;
        end

    end

    return prev_color;

endfunction


function automatic color_t playing_stats(input color_t prev_color);
    color_t color;

    color = prev_color;

    // Minutes: tens digit
    color = render_letter(color, WHITE, 270, 410,
                            number[minutes / 10]);

    // Minutes: ones digit
    color = render_letter(color, WHITE, 290, 410,
                            number[minutes % 10]);

    // Colon
    color = render_letter(color, WHITE, 310, 410,
                            letter[0]);

    // Seconds: tens digit
    color = render_letter(color, WHITE, 330, 410,
                            number[seconds / 10]);

    // Seconds: ones digit
    color = render_letter(color, WHITE, 350, 410,
                            number[seconds % 10]);

    return color;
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
    color_t color;
    color = prev_color;
    for(int i = 0; i < 5; i++) begin
        // ranking
        color = render_letter(prev_color, WHITE,180,((2*40)+230), number[i+1]);
        color = render_letter(prev_color, WHITE,200,((2*40)+230), letter[1]);
        color = render_letter(prev_color, WHITE,220,((2*40)+230), letter[1]);
        color = render_letter(prev_color, WHITE,240,((2*40)+230), letter[1]);
        color = render_letter(prev_color, WHITE,260,((2*40)+230), letter[1]);
        color = render_letter(prev_color, WHITE,280,((2*40)+230), letter[1]);
        color = render_letter(prev_color, WHITE,300,((2*40)+230), letter[1]);
    end
    return color;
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
    color_t color;
    color = prev_color;
    // game over
    color = render_letter(prev_color, WHITE, 150, 300, letter[7]);
    color = render_letter(prev_color, WHITE, 170, 300, letter[1]);
    color = render_letter(prev_color, WHITE, 190, 300, letter[13]);
    color = render_letter(prev_color, WHITE, 210, 300, letter[5]);
    // 20 pixel space inbetween words
    color = render_letter(prev_color, WHITE, 250, 300, letter[15]);
    color = render_letter(prev_color, WHITE, 270, 300, letter[22]);
    color = render_letter(prev_color, WHITE, 290, 300, letter[5]);
    color = render_letter(prev_color, WHITE, 310, 300, letter[18]);
    return color;
endfunction


//===========Main Logic===========//

always_comb begin
    if (video)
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
    else rgb = BLACK;

end

endmodule

/*
TODO:
    - currently place_sprite uses a max sprite size of 12800 pixels (not optimal)
        - This is because verilog does not allow dynamic array sizes
    - possbility: Store all sprites in a single array and store offsets for each sprite
        - would need to consider same/different color palettes.
*/
