// generates car x position and y speed, or map scroll speed.
import game_params::*;
module car (
    input logic rst,
    input logic clk,
    input logic new_game,
    input logic frame_tick,
    input logic left,
    input logic right,
    input logic up,
    input logic down,
    input logic turbo,
    output logic [9:0] car_x,
    output logic [3:0] scroll_speed
);

    game_params::speed_t x_speed, y_speed;
    logic signed [10:0] next_x;

    xy_speed u_xy_speed (.rst(rst), .clk(clk), .frame_tick(frame_tick),
                        .left(left), .right(right), .up(up), .down(down),
                        .turbo(turbo), .y_speed(y_speed), 
                        .new_game(new_game), .x_speed(x_speed));

    // Sign shenanigans so steering speed can add signed + unsigned.
    always_comb begin
        next_x = $signed({1'b0, car_x}) + x_speed;
        scroll_speed = y_speed[3:0];
    end


    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            car_x <= 10'd320;
        end
        else if (frame_tick) begin
            if (next_x < MIN_X) begin
                car_x <= MIN_X;
            end
            else if (next_x > MAX_X - CAR_W) begin
                car_x <= MAX_X - CAR_W;
            end 
            else begin
                car_x <= next_x[9:0];
            end 
        end
    end


endmodule
