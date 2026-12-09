module potholes #(
    parameter logic [3:0] MAX_POTHOLES = 16;
    // We are treating current y as 40.
    parameter logic [9:0] TOP_Y_DISTANCE_TO_CURR_Y = 440;
) (
    logic input clk,
    logic input rst,
    logic input frame_tick,
    logic input [13:0] curr_y,
    logic output [MAX_POTHOLES - 1:0] pothole_positions
);

    logic [15:0] random_num;
    
    logic [13:0] dist_since_last_pothole, last_pothole_y;
    logic [13:0] last_pothole_y;

    typedef struct packed {
        logic active;
        // 00 is small, 01 is med, 10 is large.
        logic [1:0] size;
        // top-left corner.
        logic [9:0] x;
        logic [13:0] world_y;
    } pothole_array

    pothole_array [MAX_POTHOLES - 1: 0] pothole_positions;

    rng u_rng(.clk(clk), .rst(rst), .random_num(random_num));

    always_ff @(posedge clk) begin
        if (rst) begin
            dist_since_last_pothole <= 40;
            last_pothole_y <= 0;
            genvar i;
            for (i = 0; i < MAX_POTHOLES; i += 1) begin
                pothole_array[i].active <= 0;
            end
        end
        else if (dist_since_last_pothole >= 40 & random_num[0]) begin
            genvar i;
            for (i = 0; i <= random_num[1:0]; i += 1) begin
                genvar y;
                for (y = 0; y <= MAX_POTHOLES; y += 1) begin
                    if (~pothole_positions[y].active) begin
                        pothole_positions[y].active <= 1;
                        if (random_num[1:0] == 4) begin
                            pothole_positions[y].size <= 3;
                        end
                        else begin
                            pothole_positions[y].size <= random_num;
                        end
                        if (random_num[9:0] >= MAX_X) begin
                            pothole_positions[y].size <= 
                                random_num[9:0] - MAX_X;
                        end
                        else begin
                            pothole_positions[y].size <= random_num[9:0];
                        end
                        pothole_positions[y].world_y <= 
                            curr_y + TOP_Y_DISTANCE_TO_CURR_Y;
                        break;
                    end
                end
            end
            genvar y;
            for (y = 0; i <= MAX_POTHOLES; y ++ 1) begin
                if (pothole_positions[y].active 
                    & pothole_positions[y].world_y <= curr_y - 40) begin
                    pothole_positions[y].active <= 0;
                end
            end
        end
        else begin
            dist_since_last_pothole = curr_y - last_pothole_y;
        end
    end

endmodule