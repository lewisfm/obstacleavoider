// y position is map position not car position.
module position #(
    parameter logic [9:0] MAX_X = 10'd640,
    parameter logic [9:0] MIN_X = 10'd0,
    parameter logic [13:0] MAX_Y = 14'd16384,
    parameter logic [13:0] MIN_Y = 14'd0
) (
    input logic rst,
    input logic clk,
    input logic frame_tick,
    output logic car_x,
    output logic y
);

    logic [2:0] x_speed, y_speed;

    speed xy_speed (.rst(rst), .clk(clk), .frame_tick(frame_tick), 
                    .x_speed(x_speed), .y_speed(y_speed), )

    always_ff @(posedge clk) begin
        if (rst) begin
            car_x = 10'd320;
            y = 14'd0;
        end
        else if (frame_tick) begin
            car_x <= (car_x + x_speed >= MAX_X) ? 
                MAX_X -  1 : 
                (car_x + x_speed >= MIN_X ? car_x + x_speed : MIN_X);
            world_y <= (world_y + y_speed >=  MAX_Y) ? 
                MAX_Y -  1 : 
                (world_y + y_speed >= MIN_Y ? world_y + y_speed : MIN_Y);
        end
    end

endmodule