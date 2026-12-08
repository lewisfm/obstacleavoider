module timer (
    logic input frame_tick,
    logic input rst,
    logic input stop,
    logic output [3:0] minutes,
    logic output [5:0] seconds
);

    logic [5:0] frames;

    always_ff @(posedge frame_tick) begin
        if (rst) begin
            frames <= 0;
            seconds <= 0;
            minutes <= 0;
        end
        else if (~stop) begin
            if (frames == 59) begin
                frames <= 0;
                if seconds == 59 begin
                    seconds <= 0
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
