module state_input (
    logic input clk,
    logic input rst,
    logic input curr_input,
    logic input y_position,
    logic ouptut [1:0] state_input
);

    always_ff @(posedge clk) begin
        if (rst) begin
            state_input <= 2'b00;
        end
        else if (y_position >= MAX_Y - 1) begin
            state_input <= 2'b11;
        end
        else if (health <= 0) begin
            state_input <= 2'b10;
        end
        else if (curr_input) begin
            state_input <= 2'b01;
        end
        else begin
            state_input <= 2'b00;
        end
    end
endmodule