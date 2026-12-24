// Keyboard module to allow user to enter their name.
import game_params::*;
module keyboard (
    input logic clk,
    input logic rst,
    input logic frame_tick,
    input logic new_game,
    input logic up,
    input logic down, 
    input logic left,
    input logic right,
    input logic press,
    input logic start_keyboard,
    input logic [1:0] game_state,
    output logic [1:0] cursor_row,
    output logic [2:0] cursor_col,
    output logic [0:5][4:0] name,
    output logic enter
);

    logic [2:0] current_name_index;

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            enter <= 0;
            cursor_row <= 0;
            cursor_col <= 0;
            for (int i = 0; i < 6; i += 1) begin
                name[i] <= 5'b0;
            end
            current_name_index <= 0;
        end
        else if (frame_tick & game_state == win_game & start_keyboard) begin
            int row_tick;
            int col_tick;
            row_tick = 0;
            col_tick = 0;
            // If non enter key pressed adds key index to name.
            if (press & current_name_index <= 5 & ~enter
                    & ((cursor_row * 7) + cursor_col) != ENTER_LOCATION) begin
                // Space key.
                if (((cursor_row * 7) + cursor_col) == 26) begin
                    name[current_name_index] <= 0;
                end
                // All other keys.
                else begin
                    name[current_name_index] <= 
                        ((cursor_row * 7) + cursor_col) + 1;
                end
                current_name_index <= current_name_index + 1;
            end
            // Enter pressed so keyboard is done.
            else if (((cursor_row * 7) + cursor_col) == ENTER_LOCATION 
                        & press) begin
                enter <= 1;
            end

            // Calculating next tick for row and column
            if (up) begin
                row_tick = -1;
            end
            else if (down) begin
                row_tick = 1;
            end
            if (left) begin
                col_tick = -1;
            end
            else if (right) begin
                col_tick = 1;
            end

            // Logic to calulcate current position, includes wrapping. Wraps
            // to same row/column with column/row switched.
            if (row_tick + $signed({1'b0, cursor_row}) < 0) begin
                cursor_row <= KEYBOARD_ROWS - 1;
            end
            else if (row_tick + $signed({1'b0, cursor_row}) 
                        >= KEYBOARD_ROWS) begin
                cursor_row <= 0;
            end
            else begin
                cursor_row <= cursor_row + row_tick;
            end
            if (col_tick + $signed({1'b0, cursor_col}) < 0) begin
                cursor_col <= KEYBOARD_COLS - 1;
            end
            else if (col_tick + $signed({1'b0, cursor_col}) 
                        >= KEYBOARD_COLS) begin
                cursor_col <= 0;
            end
            else begin
                cursor_col <= cursor_col + col_tick;
            end
        end
    end






endmodule
