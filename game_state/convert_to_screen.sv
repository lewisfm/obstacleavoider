// Converts pothole y position, which iw world y, into screen y.
import game_params::*;
module convert_to_screen (
    input [MAX_POTHOLES-1:0][POTHOLE_BITS-1:0] pothole_positions_w,
    input logic [13:0] curr_y,
    output logic [MAX_POTHOLES-1:0][POTHOLE_SCREEN_BITS-1:0] pothole_positions
);

    game_params::pothole_t w;
    game_params::pothole_screen_t p;

    always_comb begin
        for (int i = 0; i < MAX_POTHOLES; i += 1) begin
            w = pothole_positions_w[i];
            p.active = w.active;
            p.size = w.size;
            p.x = w.x;
            p.y = (CAR_Y + CAR_H) - (w.y - curr_y);
            pothole_positions[i] = p;
        end
    end

endmodule
