typedef logic [7:0] savedata_t;

//===========Data Types===========//

typedef struct packed {
    logic [9:0] x;
    logic [9:0] y;
} point;

typedef enum logic [1:0] {
    Menu = 2'b00,
    Playing = 2'b01,
    Leaderboard = 2'b10,
    Gameover = 2'b11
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
);


//===========Local Variables===========//

// Colors
localparam color_t WHITE = 6'b111111;
localparam color_t RED = 6'b110000;
localparam color_t DARK_GREEN = 6'b001000;
localparam color_t GREEN = 6'b001100;
localparam color_t BLACK = 6'b000000;
localparam color_t LIGHT_GREEN = 6'b011100;
localparam color_t DIRTY_GREEN = 6'b011000;
localparam color_t BLUE = 6'b000011;
localparam color_t YELLOW = 6'b111100;
localparam color_t BROWN = 6'b100100;
localparam color_t GRAY = 6'b101010;
localparam color_t PINK = 6'b110011;

// Screen dimensions
localparam int SCREEN_WIDTH = 480;
localparam int SCREEN_HEIGHT = 640;


//===========Sprites===========//

logic sprite_A [0:399];
logic sprite_B [0:399];
logic sprite_C [0:399];

// Load sprites from files
initial begin
    $readmemb("sprites/letters/A.mem", sprite_A);
    $readmemb("sprites/letters/B.mem", sprite_B);
    $readmemb("sprites/letters/C.mem", sprite_C);
end


//==========Rendering Functions===========//


// Type letter
function automatic color_t render_letter(
    point pixel,
    color_t prev_color,
    color_t text_color,
    logic [9:0] x,
    logic [9:0] y,
    logic sprite [0:399]
);

    int sprite_x, sprite_y;
    int sprite_index;

    if (pixel.x >= x && pixel.x < x + 20 &&
        pixel.y >= y && pixel.y < y + 20) begin

        sprite_x = int'(pixel.x) - int'(x);
        sprite_y = int'(pixel.y) - int'(y);

        sprite_index = sprite_y * 20 + sprite_x;

        if (sprite[sprite_index])
            return text_color;
    end

    return prev_color;

endfunction


//===========Menu===========//

// Menu
function automatic color_t render_menu(point pixel, savedata_t savedata);
    color_t color;
 
    color = menu_background(pixel);
    color = menu_text(pixel, color, savedata);

    return color;
endfunction


// Menu background
function color_t menu_background(point pixel);
    return YELLOW;
endfunction


// Menu text
function automatic color_t menu_text(point pixel, color_t prev_color, savedata_t savedata);
    color_t color = prev_color;

    color = render_letter(pixel, color, PINK, 100, 100, sprite_A);
    color = render_letter(pixel, color, PINK, 120, 100, sprite_B);
    color = render_letter(pixel, color, PINK, 140, 100, sprite_C);

    return color;
endfunction


//===========Playing===========//

// Playing
function automatic color_t render_playing(point pixel, point car_pos, point [2:0] pothole_pos);
    color_t color;

    color = playing_background(pixel);
    color = playing_potholes(pixel, color, pothole_pos);
    color = playing_car(pixel, color, car_pos);
    color = playing_stats(pixel, color);

    return color;
endfunction


// Playing background
function color_t playing_background(point pixel);
    if (pixel.x < 100 || pixel.x > 380) begin // Grass (left and right)
        return GREEN;
    end else begin // Road (middle)
        return GRAY;
    end
endfunction


// Playing potholes
function color_t playing_potholes(point pixel, color_t prev_color, point [2:0] pothole_pos);
    for (int i = 0; i < 3; i++) begin
        if (pixel.x >= pothole_pos[i].x && pixel.x < pothole_pos[i].x + 20 
            && pixel.y >= pothole_pos[i].y && pixel.y < pothole_pos[i].y + 20) begin // Potholes
            return BROWN;
        end
    end
    return prev_color;
endfunction


// Playing car
function color_t playing_car(point pixel, color_t prev_color, point car_pos);
    if (pixel.x >= car_pos.x && pixel.x < car_pos.x + 20 
        && pixel.y >= car_pos.y && pixel.y < car_pos.y + 40) begin // Car
        return RED;
    end
    return prev_color;
endfunction


// Playing stats
function color_t playing_stats(point pixel, color_t prev_color);
    if (pixel.y > 500) begin // Stats (bottom of screen)
        return BLACK;
    end
    return prev_color;
endfunction

//===========Leaderboard===========//

// Leaderboard
function automatic color_t render_leaderboard(point pixel, savedata_t savedata);
    color_t color;
    
    color = leaderboard_background(pixel);
    color = leaderboard_text(pixel, color);

    return color;
endfunction


// Leaderboard background
function color_t leaderboard_background(point pixel);
    return BLUE;
endfunction


// Leaderboard text
function color_t leaderboard_text(point pixel, color_t prev_color);
    return prev_color;
endfunction


//===========Gameover===========//

// Gameover
function automatic color_t render_gameover(point pixel, savedata_t savedata);
    color_t color;

    color = gameover_background(pixel);
    color = gameover_text(pixel, color);

    return color;
endfunction


// Gameover background
function color_t gameover_background(point pixel);
    return RED;
endfunction


// Gameover text
function color_t gameover_text(point pixel, color_t prev_color);
    return prev_color;
endfunction


//===========Main Logic===========//

always_comb begin
    case (state)
        Menu: rgb = render_menu(pixel, savedata);
        Playing: rgb = render_playing(pixel, car_pos, pothole_pos);
        Leaderboard: rgb = render_leaderboard(pixel, savedata);
        Gameover: rgb = render_gameover(pixel, savedata);
        default: rgb = BLACK;
    endcase
end

endmodule
