// ... --binary --timing --sv --top-module VGA_renderer_tb VGA_renderer.sv VGA_renderer_tb.sv
// ./obj_dir/VVGA_renderer_tb
// convert input.ppm output.png

import savedata::*;
import game_params::*;


module VGA_renderer_tb;

    // Inputs to VGA_render
    logic video;
    logic [3:0] minutes;
    logic [5:0] seconds;
    logic [6:0] health;

    point car_pos;
    game_params::pothole_screen_t [2:0] potholes;

    savedata_t save_data_tb;
    point pixel;
    game_states state;

    // Output from VGA_render
    logic [5:0] rgb;

    // Screen dimensions
    localparam int WIDTH = 640;
    localparam int HEIGHT = 480;

    // Instantiate the renderer
    VGA_render #(
        .POTHOLES(3)
    ) dut (
        .video(video),
        .minutes(minutes),
        .seconds(seconds),
        .health(health),
        .car_pos(car_pos),
        .potholes(potholes),
        .save_data(save_data_tb),
        .pixel(pixel),
        .state(state),
        .rgb(rgb)
    );

    // Render an entire screen and save it as a PPM image
    task automatic render_screen(
        input game_params::game_states screen_state,
        input string filename
    );

        integer file;
        integer x, y;

        begin
            file = $fopen(filename, "w");

            if (file == 0)
                $fatal("Could not open output file");

            // PPM image header
            $fdisplay(file, "P3");
            $fdisplay(file, "%0d %0d", WIDTH, HEIGHT);
            $fdisplay(file, "255");

            // Select which screen to render
            state = screen_state;

            // Visit every pixel
            for (y = 0; y < HEIGHT; y = y + 1) begin
                for (x = 0; x < WIDTH; x = x + 1) begin

                    pixel.x = 10'(x);
                    pixel.y = 10'(y);

                    // Allow combinational logic to update
                    #1;

                    // Convert RGB222 to standard RGB888
                    $fwrite(file, "%0d %0d %0d ",
                        rgb[5:4] * 85,
                        rgb[3:2] * 85,
                        rgb[1:0] * 85
                    );
                end

                $fwrite(file, "\n");
            end

            $fclose(file);

            $display("Finished rendering %s", filename);
        end

    endtask


    // Initialize inputs and render all screens
    initial begin

    video = 1;
    save_data_tb = savedata::TEST_DATA;

    minutes = 1;
    seconds = 30;
    health = 100;

        // Initial car position
        car_pos.x = 200;
        car_pos.y = 300;

        // Initial pothole positions
        potholes[0].active = 1;
        potholes[0].x = 150;
        potholes[0].y = 100;
        potholes[0].size = 0;

        potholes[1].active = 1;
        potholes[1].x = 250;
        potholes[1].y = 200;
        potholes[1].size = 1;

        potholes[2].active = 1;
        potholes[2].x = 300;
        potholes[2].y = 350;
        potholes[2].size = 2;

        // Generate all four screens
        render_screen(game_params::start_screen, "menu.ppm");
        render_screen(game_params::in_game, "playing.ppm");
        render_screen(game_params::win_game, "leaderboard.ppm");
        render_screen(game_params::lose_game, "gameover.ppm");

        $display("All screens rendered!");

        $finish;
    end

endmodule
