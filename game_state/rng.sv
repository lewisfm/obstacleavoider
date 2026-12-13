// Random number generator using LFSR, returns a 50 bit bus.
module rng (
    input logic clk,
    input logic rst,
    input logic new_game,
    output logic [49:0] random_num = 45'b1
);

    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            random_num <= 45'b1;
        end
        else begin
            random_num <= {random_num[48:0], random_num[49] ^ random_num[48]
                                            ^ random_num[23] ^ random_num[22]};
        end
    end
endmodule
