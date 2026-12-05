// I'm gonna track all the objects by the map y
module map (
    // these are gonna propagate down to all others, they come from game_state
    // or top.
    input logic clk,
    input logic rst,
    input logic frame_tick
);

    logic [13:0] y;
    logic [9:0] car_x;
    position xy_position (.rst(rst), .clk(clk), .frame_tick(frame_tick)
                        .car_x(car_x), .y(y));
    potholes pothole_positions ();

endmodule