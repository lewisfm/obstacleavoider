// Generates current minutes and seconds for a run.
module timer (
    input logic clk,
    input logic frame_tick,
    input logic rst,
    input logic new_game,
    output logic [3:0] minutes,
    output logic [5:0] seconds
);

    logic [5:0] frames;

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            frames <= 0;
            seconds <= 0;
            minutes <= 0;
        end
        else if (frame_tick) begin
            if (frames == 59) begin
                frames <= 0;
                if (seconds == 59) begin
                    seconds <= 0;
                    minutes <= minutes + 1;
                end
                else begin
                    seconds <= seconds + 1;
                end
            end
            else begin
                frames <= frames + 1;
            end
        end
    end



endmodule
