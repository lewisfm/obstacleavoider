// y speed is map speed not car speed.
module xy_speed 
    import game_params::*; 
(
    input logic rst,
    input logic clk,
    input logic frame_tick,
    // directional inputs
    input logic left,
    input logic right,
    input logic up,
    input logic down,
    input logic turbo,
    input logic new_game,
    output logic [2:0] y_speed,
    output logic [2:0] x_speed
);


    logic [2:0] x_accel, y_accel = 3'b0;

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            x_speed <= 0;
            y_speed <= 0;
        end
        // left/up is negative
        else if (frame_tick) begin
            x_accel <= x_accel + (X_ACCEL_SPEED * (-1 * left)) + 
                        (X_ACCEL_SPEED * right) + 
                        (BOOST_X_ACCEL_SPEED * turbo);
            y_accel <= y_accel + (Y_ACCEL_SPEED * (-1 * up)) + 
                        (Y_ACCEL_SPEED * (down)) + 
                        (BOOST_Y_ACCEL_SPEED * turbo);
            if ((x_speed + x_accel <= MAX_X_SPEED_TURBO && turbo) 
                || (x_speed + x_accel <= MAX_X_SPEED && 
                    x_speed + x_accel >= MIN_X_SPEED)) begin
                x_speed <= x_speed + x_accel;
            end
            else if (turbo) begin
                x_speed <= MAX_X_SPEED_TURBO;
            end
            else if (x_speed + x_accel <= MIN_X_SPEED) begin
                x_speed <= MIN_X_SPEED;
            end
            else if (x_speed + x_accel >= MAX_X_SPEED) begin
                x_speed <= MAX_X_SPEED;
            end
            if ((y_speed + y_accel <= MAX_Y_SPEED_TURBO && turbo) 
                || (y_speed + y_accel <= MAX_Y_SPEED && 
                    y_speed + y_accel >= MIN_Y_SPEED)) begin
                y_speed <= y_speed + y_accel;
            end
            else if (turbo) begin
                y_speed <= MAX_Y_SPEED_TURBO;
            end
            else if (x_speed + x_accel <= MIN_Y_SPEED) begin
                y_speed <= MIN_Y_SPEED;
            end
            else if (y_speed + y_accel >= MAX_Y_SPEED) begin
                y_speed <= MAX_Y_SPEED;
            end
        end
    end



endmodule