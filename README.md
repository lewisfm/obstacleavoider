ES04 final project.

## Overview: 
Implementation for a game where the user plays as a car on a racetrack, needing to avoid potholes and get
to the finish line as fast as possible. It includes a leaderboard where your time is your score,
and the lower your score the better. 

## To Run: 
To build and flash, connect your computer to the FPGA, run make build, and then make upload. To
run the testbenches, run make sim TB='your_testbench_here'. Requires apio and yosys-slang newest version,
here: https://github.com/povik/sv-elab/releases/tag/2026-11-24. Current apio download does
not give the most updated yosys-slang required.
IMPORTANT: Alternatively, Yosys 0.71+ includes read_slang built in (tested with pip install yowasp-yosys yowasp-nextpnr-ice40),
so you could do that too.

## Map File:  
```
obstacleavoider/
├── top.sv               Top level: PLL, VGA, renderer, controller, game logic, pins
├── VGA_clock.sv         PLL: 12 MHz board clock → 25.125 MHz pixel clock
├── VGA_sync.sv          VGA timing: row/column counters, hsync, vsync, frame_tick
├── VGA_renderer.sv      Picks each pixel's colour: screens, text, sprites
├── input.sv             NES controller reader
├── game_params.sv       Shared game constants and pothole structs
├── savedata.sv          Save data format and placeholder leaderboards
├── clock.sv             Clock rate constants; clock_gen for testbenches
├── constraints.pcf      Pin assignments
├── game_state/          Game logic
│   ├── game_logic.sv    Wraps all game logic modules
│   ├── game_state.sv    Start / in game / lose / win FSM
│   ├── state_input.sv   pressed, dead, finished flags
│   ├── car.sv, xy_speed.sv        Car position and speed
│   ├── map.sv           World position (scrolling)
│   ├── potholes.sv, rng.sv        Pothole spawning
│   ├── is_hit.sv, hit.sv, health.sv   Collisions and damage
│   ├── convert_to_screen.sv       World → screen coordinates
│   ├── timer.sv         Race timer
│   ├── keyboard.sv, rising_edge_inputs.sv   Name entry
│   └── leaderboard.sv   Top-five sorting and saving
├── savedata/            EEPROM storage
│   ├── save_load.sv     Loads and saves the leaderboard
│   └── i2c_controller.sv   I²C bus driver
└── sprites/             Sprite images, palette, and generation scripts
```

## Required Materials: 
It requires an UPduino 3.1 FPGA, a VGA monitor with a 640x480 resolution,
an EEPROM flash drive, and an NES controller. 