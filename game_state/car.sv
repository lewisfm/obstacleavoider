// y position is map position not car position.
module car   
    import game_params::*; 
(
    input logic rst,
    input logic clk,
    input logic new_game,
    input logic frame_tick,
    input logic left,
    input logic right,
    input logic up,
    input logic down,
    input logic turbo,
    output logic [9:0] car_x,
    output logic [2:0] scroll_speed
);

    logic [2:0] x_speed;

    xy_speed u_xy_speed (.rst(rst), .clk(clk), .frame_tick(frame_tick),
                        .left(left), .right(right), .up(up), .down(down),
                        .turbo(turbo), .y_speed(scroll_speed), 
                        .new_game(new_game), .x_speed(x_speed));


    always_ff @(posedge clk) begin
        if (rst) begin
            car_x = 10'd320;
        end
        else if (frame_tick) begin
            car_x <= (car_x + x_speed >= MAX_X) ? 
                MAX_X -  1 : 
                (car_x + x_speed >= MIN_X ? car_x + x_speed : MIN_X);
        end
    end

endmodule