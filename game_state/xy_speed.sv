// Returns a speed_t y_speed and x_speed based on current inputs and
// current speed. speed_t is defined in game_params.
import game_params::*;
module xy_speed (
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
    output game_params::speed_t y_speed,
    output game_params::speed_t x_speed
);

    game_params::speed_t next_x;
    game_params::speed_t next_y;

    // Uses an fsm to generate next state and current sate for speed.

    always_comb begin

        // next_x logic.
        if (right && !left) begin
            next_x = x_speed + X_ACCEL;
        end
        else if (left && !right) begin
            next_x = x_speed - X_ACCEL;
        end
        else if (x_speed > 0) begin
            next_x = (x_speed > X_ACCEL) ? x_speed - X_ACCEL : 0;
        end
        else if (x_speed < 0) begin
            next_x = (x_speed < -X_ACCEL) ? x_speed + X_ACCEL : 0;
        end
        else begin
            next_x = 0;
        end
        
        // next_y logic.
        if (down) begin
            next_y = y_speed - Y_ACCEL;
        end
        else if (turbo) begin
            next_y = y_speed + TURBO_Y_ACCEL;
        end
        else if (up) begin
            next_y = (y_speed > MAX_Y_SPEED) ? 
                        y_speed - Y_ACCEL : 
                        y_speed + Y_ACCEL;
        end
        // Settle to cruise speed.
        else if (y_speed == CRUISE_Y_SPEED) begin
            next_y = y_speed;
        end
        else begin
            next_y = (y_speed >= CRUISE_Y_SPEED) ? 
                        y_speed - Y_ACCEL :
                        y_speed + Y_ACCEL;
        end
    end

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            x_speed <= 0;
            y_speed <= 0;
        end
        // left/up is negative
        else if (frame_tick) begin
            
            // x_speed logic
            if (next_x >= MAX_X_SPEED) begin
                x_speed <= MAX_X_SPEED;
            end
            else if (next_x <= MIN_X_SPEED) begin
                x_speed <= MIN_X_SPEED;
            end
            else begin
                x_speed <= next_x;
            end

            // y_speed logic
            if (next_y <= MIN_Y_SPEED) begin
                y_speed <= MIN_Y_SPEED;
            end
            else if (turbo && next_y >= MAX_Y_SPEED_TURBO) begin
                y_speed <= MAX_Y_SPEED_TURBO;
            end
            else if (turbo) begin
                y_speed <= next_y;
            end
            else if (~down & ~up) begin
                if ((y_speed > CRUISE_Y_SPEED & next_y > CRUISE_Y_SPEED) |
                    (y_speed < CRUISE_Y_SPEED & next_y < CRUISE_Y_SPEED)) begin
                    y_speed <= next_y;
                end
                else begin
                    y_speed <= CRUISE_Y_SPEED;
                end
            end
            else if ((y_speed >  MAX_Y_SPEED && next_y < MAX_Y_SPEED) |
                        (y_speed <= MAX_Y_SPEED && next_y > MAX_Y_SPEED)) begin
                y_speed <= MAX_Y_SPEED;
            end
            else begin
                y_speed <= next_y;
            end
        end
    end



endmodule
