// y position is map position not car position.
module car #(
    parameter logic [9:0] MAX_X = 10'd640,
    parameter logic [9:0] MIN_X = 10'd0,
) (
    input logic rst,
    input logic clk,
    input logic frame_tick,
    input logic left,
    input logic right,
    input logic up,
    input logic down,
    input logic turbo,
    output logic car_x,
    output logic [2:0] scroll_speed
);

    logic [2:0] x_speed;

    xy_speed u_xy_speed (.rst(rst), .clk(clk), .frame_tick(frame_tick),
                        .left(left), .right(right), .up(up), .down(down),
                        .turbo(turbo), .y_speed(scroll_speed), 
                        .x_speed(x_speed))


    always_ff @(posedge clk) begin
        if (rst) begin
            car_x = 10'd320;
            y = 14'd0;
        end
        else if (frame_tick) begin
            car_x <= (car_x + x_speed >= MAX_X) ? 
                MAX_X -  1 : 
                (car_x + x_speed >= MIN_X ? car_x + x_speed : MIN_X);
        end
    end

endmodule