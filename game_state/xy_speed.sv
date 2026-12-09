// y speed is map speed not car speed.
module xy_speed #(
    parameter logic [2:0] MAX_X_SPEED = 3'd3,
    parameter logic [2:0] MAX_X_SPEED_TURBO = 3'd6,
    parameter logic [2:0] MAX_Y_SPEED = 3'd4,
    parameter logic [2:0] x_accel_speed = 3'd6,
    parameter logic [2:0] y_accel_speed = 3'd2,
    parameter logic [2:0] boost_accel_speed = 3'd4
) (
    input logic rst,
    input logic clk,
    input logic frame_tick,
    // directional inputs
    input logic left,
    input logic right,
    input logic up,
    input logic down,
    input logic turbo,
    output logic [2:0] y_speed,
    output logic [2:0] x_speed
);


    logic [2:0] x_accel, y_accel = 3'b0;

    always_ff @(posedge clk) begin
        if (rst) begin
            x_speed <= 0;
            y_speed <= 0;
        end
        //left/down is neg.
        else if (frame_tick) begin
            x_accel <= x_accel + (x_accel_speed * (-1 * left)) + 
                        (x_accel_speed * right);
            y_accel <=  x_accel + (x_accel_speed * up) + 
                        (x_accel_speed * (-1 * down)) + 
                        (boost_accel_speed * turbo);
            x_speed <= x_accel;
            y_speed <= y_accel;
        end
    end



endmodule