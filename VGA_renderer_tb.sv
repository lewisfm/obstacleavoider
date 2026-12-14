// ... --binary --timing --sv --top-module VGA_renderer_tb VGA_renderer.sv VGA_renderer_tb.sv
// ./obj_dir/VVGA_renderer_tb
// convert input.ppm output.png
/*
module VGA_renderer_tb;

    // Inputs to VGA_render
    logic columns;
    logic video;
    logic [3:0] minutes;
    logic [5:0] seconds;
    
    point car_pos;
    point [2:0] pothole_pos;

    savedata_t savedata;
    point pixel;
    state_t state;

    // Output from VGA_render
    logic [5:0] rgb;

    // Screen dimensions
    localparam int WIDTH = 480;
    localparam int HEIGHT = 680;

    // Instantiate the renderer
    VGA_render dut (
        .columns(columns),
        .video(video),
        .car_pos(car_pos),
        .pothole_pos(pothole_pos),
        .savedata(savedata),
        .minutes(minutes),
        .seconds(seconds),
        .pixel(pixel),
        .state(state),
        .rgb(rgb)
    );

    // Render an entire screen and save it as a PPM image
    task automatic render_screen(
        input state_t screen_state,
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

        // General inputs
        columns = 0;
        video = 1;

        // Initialize savedata
        savedata = '0;

        // Initial car position
        car_pos.x = 200;
        car_pos.y = 300;

        // Initial pothole positions
        pothole_pos[0].x = 150;
        pothole_pos[0].y = 100;

        pothole_pos[1].x = 250;
        pothole_pos[1].y = 200;

        pothole_pos[2].x = 300;
        pothole_pos[2].y = 350;

        // Generate all four screens
        render_screen(Menu, "menu.ppm");
        render_screen(Playing, "playing.ppm");
        render_screen(Leaderboard, "leaderboard.ppm");
        render_screen(Gameover, "gameover.ppm");

        $display("All screens rendered!");

        $finish;
    end

endmodule
*/