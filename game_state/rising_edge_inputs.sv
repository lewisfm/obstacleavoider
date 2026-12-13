// Changes presses to only register on their rising edge.
module rising_edge_inputs (
    input logic clk,
    input logic rst,
    input logic new_game,
    input logic frame_tick,
    input logic turboInput,
    input logic leftInput,
    input logic upInput,
    input logic rightInput,
    input logic downInput,
    output logic press_left,
    output logic press_right,
    output logic press_up,
    output logic press_turbo,
    output logic press_down
);

    logic prev_turbo, prev_left, prev_up, prev_down, prev_right;

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            prev_turbo <= 0;
            prev_up <= 0;
            prev_down <= 0;
            prev_left <= 0;
            prev_right <= 0;
        end
        else if (frame_tick) begin
            prev_turbo <= turboInput;  
            prev_right <= rightInput;
            prev_left <= leftInput;
            prev_down <= downInput;
            prev_up <= upInput;
        end
    end
    always_comb begin
        press_turbo = turboInput & ~prev_turbo;
        press_up = upInput & ~prev_up;
        press_down = downInput & ~prev_down;
        press_left = leftInput & ~prev_left;
        press_right = rightInput & ~prev_right;
    end

endmodule
