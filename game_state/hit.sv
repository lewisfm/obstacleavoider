module hit (
    logic input is_hit,
    logic input clk,
    logic input rst,
    logic output [6:0] dmg
);

    rng u_rng (.clk(clk), .rst(rst));

    always_ff @(posedge clk) begin
        if (is_hit) begin
            dmg <= u_rng[6:0];
        end
        else begin
            dmg <= 7'b0;
        end
    end

endmodule

