// Generates potholes and their locations. Returns an array of potholes,
// created by pothole_t struct in game_params.sv.
import game_params::*;
module potholes (
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic new_game,
    input logic [13:0] curr_y,
    output logic [MAX_POTHOLES-1:0][POTHOLE_BITS-1:0] pothole_positions
);

    logic [49:0] random_num;
    logic [1:0] left_to_place;
    logic [15:0] pending_cols;
    logic [13:0] row_y;
    
    logic [13:0] dist_since_last_pothole, last_pothole_y;
    game_params::pothole_t p;

    rng u_rng(.clk(clk), .rst(rst), 
                .new_game(new_game), .random_num(random_num));

    logic [3:0][9:0] xs;
    logic [3:0][1:0] sizes;
    logic [3:0][1:0] jitter;

    logic [15:0] cols;

    always_comb begin
        // Assigns random sizes of potholes.
        sizes[0] = random_num[40:39];
        sizes[1] = random_num[42:41];
        sizes[2] = random_num[44:43];
        sizes[3] = random_num[46:45];
        // Assigns random jitters to mvoe pothole by in column.
        jitter[0] = random_num[38:37];
        jitter[1] = random_num[36:35];
        jitter[2] = random_num[34:33];
        jitter[3] = random_num[32:31];
        // Assigns which columns should get pothole. map is split into
        // 16 columns. Two columns get a pothole on average.
        cols = random_num[15:0] & random_num[31:16] & random_num[46:31];
    end

    // Logic to find next column to place the pothole.
    logic [4:0] first_free_slot, first_pending_col;
    always_comb begin
        // Flags to show if there are no possible cols.
        first_pending_col = 16;
        first_free_slot= 16;
        // Finds last pending column.
        for (int i = 0; i < 16; i += 1) begin
            if (pending_cols[i]) begin
                first_pending_col = i;
            end
        end
        // Finds last non active pothole slot.
        for (int y = 0; y < 16; y += 1) begin
            // Check if active.
            if (~pothole_positions[y][POTHOLE_BITS - 1]) begin
                first_free_slot = y;
            end
        end
    end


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
        else if (frame_tick & pending_cols > 0 & left_to_place > 0) begin
                if (first_free_slot != 16 & first_pending_col != 16) begin
                    p = pothole_positions[first_free_slot];
                    p.active = 1;
                    p.been_hit = 0;
                    // Pothole size
                    if (sizes[0] == 3) begin
                        p.size = 2;
                    end
                    else begin
                        p.size = sizes[0];
                    end
                    // Pothole x
                    p.x = first_pending_col * 40 + jitter[0];
                    // Pothole y
                    p.y = row_y;
                    // Reset last pothole info and increment counters.
                    dist_since_last_pothole <= 0;
                    last_pothole_y <= curr_y + TOP_Y_DISTANCE_TO_CURR_Y;
                    pothole_positions[first_free_slot] <= p;
                    left_to_place <= left_to_place - 1;
                    pending_cols[first_pending_col] <= 0;
        end
        // Activation logic
        else if (frame_tick &
                dist_since_last_pothole >= MIN_Y_DISTANCE_TO_POTHOLES 
                // Choose a random number so there is an average jitter of
                // 16 frames after being a far enough distance from last
                // spawn, so y positions aren't deterministc.
                & (random_num[5:2] == 3'b111)) begin
                pending_cols <= cols;
                left_to_place <= random_num[1:0];
                row_y <= curr_y + TOP_Y_DISTANCE_TO_CURR_Y + POTHOLE_H2;
            end
        end
        // Distance update
        else if (frame_tick) begin
            dist_since_last_pothole <= curr_y + TOP_Y_DISTANCE_TO_CURR_Y 
                                    - last_pothole_y;
        end

        // Logic to free potholes.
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
