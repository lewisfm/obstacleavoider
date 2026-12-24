// Generates state inputs, pressed button, dead, finished based on current
// input and current state.
import game_params::*;
module state_input (
    input logic clk,
    input logic rst,
    input logic curr_input,
    input logic [13:0] y_position,
    input logic new_game,
    input logic [6:0] health,
    input logic [9:0] car_x,
    output logic pressed,
    output logic dead,
    output logic finished
);

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            pressed <= 0;
            dead <= 0;
            finished <= 0;
        end
        // If the car's bottom has crossed the finish line, finished.
        if (y_position >= FINISH_Y) begin
            finished <= 1;
        end
        else begin
            finished <= 0;
        end
        // If health below 0 or car is in the grass, dead.
        if (health <= 0 || car_x < 80 || car_x + CAR_W > 360) begin
            dead <= 1;
        end
        else begin
            dead <= 0;
        end
        if (curr_input) begin
            pressed <= 1;
        end
        else begin
            pressed <= 0;
        end
    end
endmodule
