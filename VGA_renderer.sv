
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
localparam int SCREEN_WIDTH  = 480;
localparam int SCREEN_HEIGHT = 640;


//===========Sprites===========//

localparam int MAX_SPRITE_PIXELS = 12800;
localparam int MAX_PALETTE_COLORS = 7;

// Letter sprites

logic sprite_A [0:399];
logic sprite_B [0:399];
logic sprite_C [0:399];
logic sprite_D [0:399];
logic sprite_E [0:399];
logic sprite_F [0:399];
logic sprite_G [0:399];
logic sprite_H [0:399];
logic sprite_I [0:399];
logic sprite_J [0:399];
logic sprite_K [0:399];
logic sprite_L [0:399];
logic sprite_M [0:399];
logic sprite_N [0:399];
logic sprite_O [0:399];
logic sprite_P [0:399];
logic sprite_Q [0:399];
logic sprite_R [0:399];
logic sprite_S [0:399];
logic sprite_T [0:399];
logic sprite_U [0:399];
logic sprite_V [0:399];
logic sprite_W [0:399];
logic sprite_X [0:399];
logic sprite_Y [0:399];
logic sprite_Z [0:399];

// number sprites
logic sprite_0 [0:399];
logic sprite_1 [0:399];
logic sprite_2 [0:399];
logic sprite_3 [0:399];
logic sprite_4 [0:399];
logic sprite_5 [0:399];
logic sprite_6 [0:399];
logic sprite_7 [0:399];
logic sprite_8 [0:399];
logic sprite_9 [0:399];
// colon sprite
logic sprite_colon[0:399];


initial begin
    $readmemb("sprites/letters/A.mem", sprite_A);
    $readmemb("sprites/letters/B.mem", sprite_B);
    $readmemb("sprites/letters/C.mem", sprite_C);
    $readmemb("sprites/letters/D.mem", sprite_D);
    $readmemb("sprites/letters/E.mem", sprite_E);
    $readmemb("sprites/letters/F.mem", sprite_F);
    $readmemb("sprites/letters/G.mem", sprite_G);
    $readmemb("sprites/letters/H.mem", sprite_H);
    $readmemb("sprites/letters/I.mem", sprite_I);
    $readmemb("sprites/letters/J.mem", sprite_J);
    $readmemb("sprites/letters/K.mem", sprite_K);
    $readmemb("sprites/letters/L.mem", sprite_L);
    $readmemb("sprites/letters/M.mem", sprite_M);
    $readmemb("sprites/letters/N.mem", sprite_N);
    $readmemb("sprites/letters/O.mem", sprite_O);
    $readmemb("sprites/letters/P.mem", sprite_P);
    $readmemb("sprites/letters/Q.mem", sprite_Q);
    $readmemb("sprites/letters/R.mem", sprite_R);
    $readmemb("sprites/letters/S.mem", sprite_S);
    $readmemb("sprites/letters/T.mem", sprite_T);
    $readmemb("sprites/letters/U.mem", sprite_U);
    $readmemb("sprites/letters/V.mem", sprite_V);
    $readmemb("sprites/letters/W.mem", sprite_W);
    $readmemb("sprites/letters/X.mem", sprite_X);
    $readmemb("sprites/letters/Y.mem", sprite_Y);
    $readmemb("sprites/letters/Z.mem", sprite_Z);
    $readmemb("sprites/Numbers/0.mem", sprite_0);
    $readmemb("sprites/Numbers/1.mem", sprite_1);
    $readmemb("sprites/Numbers/2.mem", sprite_2);
    $readmemb("sprites/Numbers/3.mem", sprite_3);
    $readmemb("sprites/Numbers/4.mem", sprite_4);
    $readmemb("sprites/Numbers/5.mem", sprite_5);
    $readmemb("sprites/Numbers/6.mem", sprite_6);
    $readmemb("sprites/Numbers/7.mem", sprite_7);
    $readmemb("sprites/Numbers/8.mem", sprite_8);
    $readmemb("sprites/Numbers/9.mem", sprite_9);
    $readmemb("sprites/Numbers/colon.mem", sprite_colon);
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

    color = render_letter(color, PINK, 100, 100, sprite_S);
    color = render_letter(color, PINK, 120, 100, sprite_T);
    color = render_letter(color, PINK, 140, 100, sprite_A);
    color = render_letter(color, PINK, 160, 100, sprite_R);
    color = render_letter(color, PINK, 180, 100, sprite_T);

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

    if ((pixel.x < 100 || pixel.x > 380) & (pixel.y % 2 == 0))
        if (pixel.x % 2 == 1)
        return GREEN;
        else 
        return DIRTY_GREEN;
    else if (((pixel.x < 100 || pixel.x > 380) & (pixel.y % 2 == 1)))
        if (pixel.x % 2 == 1)
        return LIGHT_GREEN;
        else
        return DARK_GREEN;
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
 color_t color;
    if (pixel.y > 500)
        return BLACK;
    else
        // minutes
        if (minutes > 9)
            color = render_letter(prev_color, WHITE,190, 550, sprite_1);
        else
            color = render_letter(prev_color, WHITE, 190, 550, sprite_0);
        // colon
        color = render_letter(prev_color, WHITE,210 ,550 , sprite_colon);
        // seconds
        if (seconds > 49)
            color = render_letter(prev_color, WHITE,230 ,550 , sprite_5);
        else if (seconds > 39)
            color = render_letter(prev_color, WHITE,230 ,550 , sprite_4);
        else if (seconds > 19)
            color = render_letter(prev_color, WHITE,230 ,550 , sprite_3);
        else if (seconds > 10)
            color = render_letter(prev_color, WHITE,230 ,550 , sprite_2);
        else if (seconds > 9)
            color = render_letter(prev_color, WHITE,230 ,550 , sprite_1);
        else
            color = render_letter(prev_color, WHITE,230 ,550 , sprite_0);
        if (((seconds - 9) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_9);
        else if (((seconds - 8) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_8);
        else if (((seconds - 7) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_7);
        else if (((seconds - 6) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_6);
        else if (((seconds - 5) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_5);
        else if (((seconds - 4) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_4);
        else if (((seconds - 3) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_3);
        else if (((seconds - 2) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_2);
        else if (((seconds - 1) % 10) == 0)
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_1);
        else
            color = render_letter(prev_color, WHITE,250 ,550 , sprite_0);
        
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
    color_t color;
    
    color = render_letter(prev_color, WHITE, 150, 300, sprite_G);
    color = render_letter(prev_color, WHITE, 170, 300, sprite_A);
    color = render_letter(prev_color, WHITE, 190, 300, sprite_M);
    color = render_letter(prev_color, WHITE, 210, 300, sprite_E);
    // 20 pixel space inbetween words
    color = render_letter(prev_color, WHITE, 250, 300, sprite_O);
    color = render_letter(prev_color, WHITE, 270, 300, sprite_V);
    color = render_letter(prev_color, WHITE, 290, 300, sprite_E);
    color = render_letter(prev_color, WHITE, 310, 300, sprite_R);
    return prev_color;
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
    else rgb =BLACK;

end

endmodule

/*
TODO:
    - currently place_sprite uses a max sprite size of 12800 pixels (not optimal)
        - This is because verilog does not allow dynamic array sizes
    - possbility: Store all sprites in a single array and store offsets for each sprite
        - would need to consider same/different color palettes.
*/
