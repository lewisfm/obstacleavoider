module is_hit @(
    parameter logic [4:0] MAX_POTHOLES = 16;
) (
    logic input clk,
    logic input rst,
    logic input frame_tick,
    logic input [9:0] car_x,
    logic input [13:0] curr_y,
    logic input [MAX_POTHOLES - 1:0] pothole_positions,
    logic output is_hit
);

    always_ff @(posedge frame_tick) begin
        if (rst) begin
            is_hit <= 0
        end
        else if (is_hit) begin
            is_hit <= 0
        end
        else begin
            genvar i;
            for (i = 0; i < MAX_POTHOLES; i += 1) begin
                if (pothole_positions[i].active) begin
                    if (car_x >= pothole_positions[i].x & 
                        car_x <= pothole_positions[i].x
                        pothole_positions[i].world_y) begin
                        is_hit <= 1;
                    end
                end
            end
        end
    end

endmodule