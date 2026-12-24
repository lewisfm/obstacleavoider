// VGA row/col/sync signal generator.
module vga (
    input logic clk,
    output logic hsync,
    output logic vsync,
    output logic frame_tick,
    output logic video_on,
    output logic [9:0] row,
    output logic [9:0] col
);
    logic [9:0] col_counter = '0, row_counter = '0;
    assign row = row_counter;
    assign col = col_counter;
    // logic [1:0] pat_red, pat_green, pat_blue;
    // logic video_on;

    assign video_on = col < 10'd640 && row < 10'd480;
    assign frame_tick = col == '0 && row == '0;

    // Syncs are active-low.
    // vis + front = 640 + 16, total - back = 800 - 48
    assign hsync = !(col_counter > 10'd656 && col_counter < 10'd752);
    // vis + front = 480 + 10, total - back = 525 - 33
    assign vsync = !(row_counter > 10'd490 && row_counter < 10'd520);

    always_ff @(posedge clk) begin
        if (col_counter == 10'd799) begin : eol
            col_counter <= 10'd0;
            if (row_counter == 10'd524) row_counter <= 10'd0;
            else row_counter <= row_counter + 10'd1;
        end else begin
            col_counter <= col_counter + 10'd1;
        end
    end


endmodule
