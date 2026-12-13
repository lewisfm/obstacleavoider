// Save data types shared by save_load and the leaderboard.
package savedata;
    // Short character, 0 is space and 1 to 26 is A-Z.
    typedef logic [4:0] char5_t;
    localparam NAME_LEN = 6;
    typedef char5_t [0:NAME_LEN-1] name_t;

    typedef struct packed {
        // Name of the player, as an exactly 6-character-long string.
        // Player name is 0:4 instead of 4:0 so that element 0 is stored first in EEPROM.
        name_t player_name;
        // The time, in seconds, of the player's run.
        logic [9:0] score_time;
    } score_t;

    // All save data for the save. This is a multiple of 8 to make it easy to use with EEPROM.
    typedef struct packed {
        // 5 most recent scores, or high scores if we get it working.
        score_t [0:4] scores;
        // Used internally by save_load to detect invalid data. Save data is only valid if this is
        // all zeros.
        logic [7:0]   invalid;
    } savedata_t;

    // Encode an ASCII string as a name.
    function automatic name_t name(input logic [8*NAME_LEN-1:0] data);
        name_t out = '0;
        int cursor = 0;
        for (int i = NAME_LEN - 1; i >= 0; i--) begin
            logic [7:0] chr = data[8*i+:8];
            // A-Z mapped to 1-26
            if (chr >= "A" && chr <= "Z") out[cursor] = 5'(chr - "A" + 1);
            // a-z also mapped to 1-26
            else if (chr >= "a" && chr <= "z") out[cursor] = 5'(chr - "a" + 1);
            // Everything else mapped to a 0 (which is a space). Also, strings that are too short
            // are padded with NULL bytes at the front so we need to ignore them.
            if (chr != 0) cursor++;
        end
        return out;
    endfunction

`ifndef SYNTHESIS
    // Decode a name into a string. Uses $sformatf because string concatenation inside a
    // function crashes iverilog.
    function automatic string decode_name(input name_t data);
        string out = "";
        for (int i = 0; i < NAME_LEN; i++) begin
            if (data[i] == '0) out = $sformatf("%s ", out);
            else if (data[i] <= 26) out = $sformatf("%s%c", out, 8'(data[i] - 1 + "A"));
            else out = $sformatf("%s?", out);
        end
        return out;
    endfunction

    function automatic void print_save(input savedata_t save);
        score_t [0:4] scores = save.scores;
        $display(">> Save Data Contents [invalid=%b] <<", save.invalid);
        for (int i = 0; i < $size(scores); i++) begin
            $display("Scores[%0d] = %0s, %3d", i, decode_name(scores[i].player_name),
                     scores[i].score_time);
        end
    endfunction
`endif

    // Concatenation instead of '{...} because iverilog can't handle assignment patterns for
    // packed structs. Fields are {scores, invalid} and {player_name, score_time}.

    // Save data used for testing.
    localparam savedata_t TEST_DATA = {
        {
            {name("Lewis"), 10'd100},
            {name("Tadgh"), 10'd200},
            {name("Ivan"), 10'd300},
            {name("Matthw"), 10'd400},
            {name("Alex"), 10'd500}
        },
        8'b0
    };

    // Save data which is used when loading fails.
    localparam savedata_t FAIL_DATA = {
        {
            {name("ERROR"), 10'd1023},
            {name("CANT"), 10'd1023},
            {name("TALK"), 10'd1023},
            {name("TO"), 10'd1023},
            {name("EEPROM"), 10'd1023}
        },
        8'b0
    };

    // Save data which is used before data is ready.
    localparam savedata_t EMPTY_DATA = {
        {
            {name("LDRBRD"), 10'd1023},
            {name("IS NOT"), 10'd1023},
            {name("READY"), 10'd1023},
            {name("PLEASE"), 10'd1023},
            {name("WAIT"), 10'd1023}
        },
        8'b0
    };
endpackage
