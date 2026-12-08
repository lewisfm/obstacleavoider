module health #(
    parameter logic [6:0] MAX_HEALTH = 7'd100
) (
    // Setting to a crazy bit amount so no overflows issues.
    input logic [6:0] hit_amount,
    input logic rst,
    input logic clk,
    output logic [6:0] health
);

    always_ff @(posedge clk) begin
        if (rst) begin
            health <= MAX_HEALTH;
        end
        else if (hit) begin
            if (hit_amount >= health) begin
                health <= '0;
            end
            else begin
                health <= health - hit_amount[6:0];
            end
        end
    end
endmodule