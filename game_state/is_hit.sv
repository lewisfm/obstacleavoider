module is_hit 
    import game_params::*;
(
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic new_game,
    input logic [9:0] car_x,
    input logic [13:0] curr_y,
    input pothole_t [MAX_POTHOLES - 1:0] pothole_positions,
    output logic is_hit
);

    logic [7:0] i_frames;

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            is_hit <= 0;
        end
        else if (frame_tick) begin
            if (i_frames > 0) begin
                if (i_frames >= HIT_COOLDOWN) begin
                    i_frames <= 0;
                    is_hit <= 0;
                end
                else begin
                    i_frames <= i_frames + 1;
                end
            end
            else begin
                for (int i = 0; i < MAX_POTHOLES; i += 1) begin
                    if (pothole_positions[i].active && 
                        ~pothole_positions[i].been_hit) begin
                        if (pothole_positions[i].x <= car_x && 
                            pothole_positions[i].x 
                                + POTHOLE_W[pothole_positions[i].size] >= car_x &&
                            pothole_positions[i].y <= curr_y &&
                            pothole_positions[i].y 
                                + POTHOLE_H[pothole_positions[i].size] >= curr_y) begin
                            is_hit <= 1;
                            i_frames <= 1;
                        end
                    end
                end
            end
        end
    end


endmodule