import game_params::*;
module potholes (
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic new_game,
    input logic [13:0] curr_y,
    output logic [MAX_POTHOLES-1:0][POTHOLE_BITS-1:0] pothole_positions
);

    logic [15:0] random_num;
    
    logic [13:0] dist_since_last_pothole, last_pothole_y;
    game_params::pothole_t p;

    rng u_rng(.clk(clk), .rst(rst), 
                .new_game(new_game), .random_num(random_num));

    always_ff @(posedge clk) begin
        // Restart logic
        if (rst | new_game) begin
            dist_since_last_pothole <= MIN_Y_DISTANCE_TO_POTHOLES;
            last_pothole_y <= 0;
            for (int i = 0; i < MAX_POTHOLES; i += 1) begin
                p = pothole_positions[i];
                p.active = 0;
                p.been_hit = 0;
                pothole_positions[i] <= p;
            end
        end
        // Activation logic
        else if (frame_tick &
                dist_since_last_pothole >= MIN_Y_DISTANCE_TO_POTHOLES 
                & (random_num[5:2] == 3'b111)) begin
            int count;
            logic placed;
            count = 0;
            for (int i = 0; i < 3; i += 1) begin
                placed = 0;
                for (int y = 0; y < MAX_POTHOLES; y += 1) begin
                        p = pothole_positions[y];
                        if (i < random_num[1:0] && ~placed && y >= count
                                && ~p.active) begin
                            p.active = 1;
                            p.been_hit = 0;
                            // Pothole size
                            if (random_num[1:0] == 3) begin
                                p.size = 2;
                            end
                            else begin
                                p.size = random_num[1:0];
                            end
                            // Pothole x
                            if (random_num[9:0] >= MAX_X - POTHOLE_W2) begin
                                if (random_num[9:0] <= MAX_X) begin
                                    p.x = 0;
                                end
                                else begin
                                    p.x = random_num[9:0] - MAX_X;
                                end
                            end
                            else begin
                                p.x = random_num[9:0];
                            end
                            p.y = curr_y + TOP_Y_DISTANCE_TO_CURR_Y + POTHOLE_H2;
                            dist_since_last_pothole <= 0;
                            last_pothole_y <= curr_y + TOP_Y_DISTANCE_TO_CURR_Y;
                            pothole_positions[y] <= p;
                            placed = 1;
                            count = y + 1;
                        end
                    end
                end
            end
        // Distance update
        else if (frame_tick) begin
            dist_since_last_pothole <= curr_y + TOP_Y_DISTANCE_TO_CURR_Y 
                                    - last_pothole_y;
        end

        // Free logic
        if (frame_tick) begin
            for (int y = 0; y < MAX_POTHOLES; y += 1) begin
                p = pothole_positions[y];
                if (p.active & p.y <= curr_y + BOTTOM_Y_DISTANCE_TO_CURR_Y) begin
                    p.active = 0;
                    p.been_hit = 0;
                     pothole_positions[y] <= p;
                end
            end
        end
    end

endmodule
