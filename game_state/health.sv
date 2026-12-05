module health #(
    parameter logic [6:0] MAX_HEALTH = 7'd100
) (
    // Setting to a crazy bit amount so no overflows issues.
    input logic [13:0] hit_amount,
    input logic rst,
    input logic clk,
    input logic hit,
    output logic [6:0] health
)

    always_ff @(posedge clk) begin
        if (rst) begin
            health <= MAX_HEALTH;
        end
        else if (hit) begin
            if (hit_amount >= health)
                health <= '0;
            else
                health <= health - hit_amount[6:0];
        end
    end
endmodule