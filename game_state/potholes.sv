module potholes
    import game_params::*;
(
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic new_game,
    input logic [13:0] curr_y,
    output pothole_t [MAX_POTHOLES - 1:0] pothole_positions
);

    logic [15:0] random_num;
    
    logic [13:0] dist_since_last_pothole, last_pothole_y;

    rng u_rng(.clk(clk), .rst(rst), 
                .new_game(new_game), .random_num(random_num));

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            dist_since_last_pothole <= 40;
            last_pothole_y <= 0;
            for (int i = 0; i < MAX_POTHOLES; i += 1) begin
                pothole_positions[i].active <= 0;
            end
        end
        else if (dist_since_last_pothole >= 40 & random_num[0] & frame_tick) begin
            for (int i = 0; i <= random_num[1:0]; i += 1) begin
                for (int y = 0; y <= MAX_POTHOLES; y += 1) begin
                    if (~pothole_positions[y].active) begin
                        pothole_positions[y].active <= 1;
                        pothole_positions[y].been_hit <= 0;
                        if (random_num[1:0] == 4) begin
                            pothole_positions[y].size <= 3;
                        end
                        else begin
                            pothole_positions[y].size <= random_num[1:0];
                        end
                        if (random_num[9:0] >= MAX_X) begin
                            pothole_positions[y].x <= 
                                random_num[9:0] - MAX_X;
                        end
                        else begin
                            pothole_positions[y].x <= random_num[9:0];
                        end
                        pothole_positions[y].y <= 
                            curr_y + TOP_Y_DISTANCE_TO_CURR_Y;
                        break;
                    end
                end
            end
            for (int y = 0; y <= MAX_POTHOLES; y += 1) begin
                if (pothole_positions[y].active 
                    & pothole_positions[y].y <= curr_y - 40) begin
                    pothole_positions[y].active <= 0;
                end
            end
        end
        else begin
            dist_since_last_pothole = curr_y - last_pothole_y;
        end
    end

endmodule