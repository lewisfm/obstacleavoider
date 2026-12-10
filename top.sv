module top (

);


    // I need the inputs, including turbo, and the frame tick. 
    // curr_y is screen y, not world y. I lied I also need clk from VGA.
    // TODO: leaderboard and keyboard input, will probably be outputs here.
    game_logic u_game_logic(.clk(), .rst(), .leftInput(), .rightInput(),
                            .upInput(), .downInput(), .turbo(), .frame_tick(),
                            .pothole_positions(), .game_state(), 
                            .minutes(minutes), .seconds(seconds), 
                            .curr_x(), .health());
endmodule
