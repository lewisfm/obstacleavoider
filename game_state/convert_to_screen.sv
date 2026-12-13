// Converts pothole y position, which iw world y, into screen y.
import game_params::*;
module convert_to_screen (
    input logic clk,
    input logic rst,
    input logic new_game,
    input logic frame_tick,
    input pothole_t [MAX_POTHOLES - 1:0] pothole_positions_w,
    input logic [13:0] curr_y,
    output pothole_screen_t [MAX_POTHOLES - 1:0] pothole_positions
);
    
    // Spreads the conversion over multiple clk cycles
    logic [4:0] convert_cycles;
    pothole_t w; 
    pothole_screen_t p; 

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            convert_cycles <= 0;
            pothole_positions <= '0;
        end
        else if (frame_tick) begin
            convert_cycles <= 16;
        end
        else if (convert_cycles > 0) begin
            // Select the current pothole to switch to screen
            // cords on this cycle.
            w = '0;
            for (int k = 0; k < MAX_POTHOLES; k++) begin
                if (k == convert_cycles - 1) begin
                    w = pothole_positions_w[k];
                end
            end
            
            // Arithmetic to change the pothole members
            p.active = w.active;
            p.size = w.size;
            p.x = w.x;
            p.y = (CAR_Y + CAR_H) - (w.y - curr_y);

            // Sets current screen  pothole to screen position
            for (int k = 0; k < MAX_POTHOLES; k++) begin
                if (k == convert_cycles - 1) begin
                    pothole_positions[k] <= p;
                end
            end
            convert_cycles <= convert_cycles - 1;
        end
    end

endmodule
