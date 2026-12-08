module rng (
    logic input clk,
    logic input rst,
    logic output [15:0] random_num
);
    logic n;
  
    assign n = r[0] ^ r[3];


    always_ff @(posedge clk) begin
        if (rst) begin
            random_num = 16'b1;
        end
        else begin
            // I fucking love hardcoding indices. genvar loop?
            q[15] <= q[14];
            q[14] <= q[13];
            q[13] <= q[12];
            q[12] <= q[11];
            q[11] <= q[10];
            q[10] <= q[9];
            q[9] <= q[8];
            q[8] <= q[7];
            q[7] <= q[6];
            q[6] <= q[5];
            q[5] <= q[4];
            q[4] <= q[3];
            q[3] <= q[2];
            q[2] <= q[1];
            q[1] <= q[0];
            q[0] <= q[15];
        end
    end
endmodule
