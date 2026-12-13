// Calculates if the car hit a pothole each frame. Returns one bit signal 
// yes/no. There are HIT_COOLDOWN (game_params.sv) frames of i-frames after 
// being hit.
import game_params::*;
module is_hit (
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic new_game,
    input logic [9:0] car_x,
    input logic [13:0] curr_y,
    input [MAX_POTHOLES-1:0][POTHOLE_BITS-1:0] pothole_positions,
    output logic is_hit
);

    // Hit logic
    function automatic logic hits(game_params::pothole_t p, logic [9:0] x,
                                     logic [13:0] y);
        logic [5:0] w;
        logic [5:0] h;
        logic x_ok;
        logic y_ok;
        h = (p.size==0) ? POTHOLE_H0 : ((p.size==1) ? POTHOLE_H1 : POTHOLE_H2);
        w =  (p.size==0) ? POTHOLE_W0 : ((p.size==1) ? POTHOLE_W1 : POTHOLE_W2);
        x_ok = (p.x < x + CAR_W) && (x < p.x + w);
        y_ok = (p.y - h < y + CAR_H) && (y < p.y);
        hits =  p.active & ~p.been_hit && x_ok && y_ok;
    endfunction

    logic [7:0] i_frames;
    logic [4:0] check_frames;

    game_params::pothole_t sel;

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            is_hit <= 0;
            i_frames <= 0;
            check_frames <= 0;
        end
        else if (frame_tick) begin
            if (i_frames > 0) begin
                if (i_frames >= HIT_COOLDOWN) begin
                    i_frames <= 0;
                end
                else begin
                    i_frames <= i_frames + 1;
                    is_hit <= 0;
                end
            end
            else begin
                check_frames <= 16;
            end
        end
        else if (check_frames > 0) begin
            sel = '0;
            for (int k = 0; k < MAX_POTHOLES; k++) begin
                if (k == check_frames - 1) begin
                    sel = pothole_positions[k];
                end
            end
            if (hits(sel, car_x, curr_y)) begin
                is_hit <= 1;
                i_frames <= 1;
            end
            check_frames <= check_frames - 1;
        end
    end



endmodule
