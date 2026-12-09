module rng 
    import game_params::*;
(
    input logic clk,
    input logic rst,
    input logic new_game,
    output logic [15:0] random_num
);
    logic n;
  
    assign n = random_num[10] ^ random_num[12] 
                ^ random_num[13] ^ random_num[15];


    always_ff @(posedge clk) begin
        if (rst | new_game) begin
            random_num = 16'b1;
        end
        else begin
            random_num[15] <= random_num[14];
            random_num[14] <= random_num[13];
            random_num[13] <= random_num[12];
            random_num[12] <= random_num[11];
            random_num[11] <= random_num[10];
            random_num[10] <= random_num[9];
            random_num[9] <= random_num[8];
            random_num[8] <= random_num[7];
            random_num[7] <= random_num[6];
            random_num[6] <= random_num[5];
            random_num[5] <= random_num[4];
            random_num[4] <= random_num[3];
            random_num[3] <= random_num[2];
            random_num[2] <= random_num[1];
            random_num[1] <= random_num[0];
            random_num[0] <= n;
        end
    end
endmodule
