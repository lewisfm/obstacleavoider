// I2C EEPROM save/load system. This is how you get the save data!
// Make a save_load and wait for `busy` to be 0.
// Then the save data from the last run is available from `loaded_data`.
// To save new data, set `save_data` to the new data and set `save` to 1.

`default_nettype none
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
    localparam savedata_t PLACEHOLDER_DATA = {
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
    localparam savedata_t EMPTY_DATA = {
        {
            {name("THE"), 10'd123},
            {name("EEPROM"), 10'd456},
            {name("IS"), 10'd789},
            {name("MISSNG"), 10'd999},
            {name("PLSFIX"), 10'd000}
        },
        8'b0
    };
endpackage

module save_load (
    input logic clk,
    input logic reset,

    // I2C bus.
    /// Data line input.
    input  wire  sda_in,
    /// Data line control.
    output logic sda_low,
    /// Clock line control.
    output logic scl_low,

    // Module control.
    input savedata::savedata_t save_data,
    output savedata::savedata_t loaded_data,
    output logic busy,
    input logic save
);
    import savedata::savedata_t;

    logic i2c_ready, command_nack, command_send, response_nack;
    logic [7:0] command_data, response_data;
    i2c::command_t command;

    logic loading = '1;
    logic saving = '0;

    typedef enum logic [2:0] {
        // Waiting to start.
        TR_IDLE,
        // Started, now sending control byte to activate the EEPROM.
        TR_CONTROL,
        // Tell EEPROM where we want to access.
        TR_SEND_ADDR,
        TR_ASK_FOR_DATA,
        TR_RECV_DATA,
        TR_WRITE_CYCLE,
        TR_STOP,
        TR_FAULT
    } transaction_t;
    transaction_t state = TR_IDLE;
    logic have_addressed = '0;

    localparam SAVEDATA_INDEX_BITS = $clog2($bits(save_data) / 8);
    localparam logic [SAVEDATA_INDEX_BITS-1:0] NSAVEDATA = $bits(save_data) / 8;
    logic [SAVEDATA_INDEX_BITS-1:0] index = '0;

    // "Parse" the incoming data as a struct. Byte 0 is the most significant.
    logic [0:NSAVEDATA-1][7:0] incoming = '1;
    savedata_t incoming_save;
    assign incoming_save = savedata_t'(incoming);

    // If we loaded invalid or missing data, use a placeholder.
    assign loaded_data   = incoming_save.invalid == '0 ? incoming_save : savedata::EMPTY_DATA;

    i2c_controller i2cc (
        .clk          (clk),
        .reset        (reset),
        .sda_in       (sda_in),
        .sda_low      (sda_low),
        .scl_low      (scl_low),
        .ready        (i2c_ready),
        .command      (command),
        .command_data (command_data),
        .command_nack (command_nack),
        .command_send (command_send),
        .response_data(response_data),
        .response_nack(response_nack)
    );

    always_ff @(posedge clk, posedge reset) begin
        if (reset) begin
            command <= i2c::CMD_IDLE;
            command_send <= '0;
            saving <= '0;
            loading <= '1;  // Load automatically on startup.
            have_addressed <= '0;
            busy <= '1;
            index <= '0;
            state <= TR_IDLE;
            incoming <= '1;
        end else begin
            busy <= loading || saving || save;
            // Holding `save` high will only save once because `busy` won't go low until it's
            // deasserted.
            if (!busy && save) begin
                saving <= '1;
                index <= '0;
                have_addressed <= '0;
            end
            // Automatically stop sending the command once the i2c controller starts working on it.
            // This lets us send a new command later, and the i2c controller doesn't become ready
            // again until we deassert `command_send`.
            if (!i2c_ready) command_send <= '0;
            else
                case (state)
                    // Haven't yet started, e.g. we're not communicating or we're doing a repeated
                    // start.
                    TR_IDLE: begin : TrIdle
                        if (response_nack) state <= TR_FAULT;
                        else if (saving || loading) begin
                            state <= TR_CONTROL;
                            command <= i2c::CMD_START;
                            command_send <= '1;
                        end
                    end
                    // We've started and now need to tell the EEPROM we're talking to it.
                    TR_CONTROL: begin : TrCtrl
                        command <= i2c::CMD_WRITE;
                        // Control code, block select, and read-not-write
                        // If we haven't addressed yet we must use write mode to send the address.
                        command_data <= {4'b1010, 3'b000, loading && have_addressed};
                        command_send <= '1;
                        if (loading && have_addressed) state <= TR_ASK_FOR_DATA;
                        else state <= TR_SEND_ADDR;
                    end
                    // We've told the EEPROM we're talking to it. Is it there? If so, let's tell it
                    // where we want to access.
                    TR_SEND_ADDR: begin : TrSendAddr
                        if (response_nack) begin
                            // A NACK while we're in the middle of saving is expected, it just means
                            // the device isn't ready for our message yet. Stop then retry.
                            if (saving && index != '0) state <= TR_STOP;
                            else state <= TR_FAULT;
                        end else begin
                            command <= i2c::CMD_WRITE;
                            // Word address we want to access. We put all data at the start.
                            command_data <= 8'(index);
                            command_send <= '1;
                            have_addressed <= '1;
                            if (loading) state <= TR_IDLE;
                            // We need to switch to read mode now which needs a new transaction.
                            else
                                state <= TR_WRITE_CYCLE;
                        end
                    end
                    TR_ASK_FOR_DATA: begin : TrAskData
                        command <= i2c::CMD_READ;
                        // If this is the last byte, we need to NACK it to tell the device to stop
                        // reading.
                        command_nack <= (index + 1 == NSAVEDATA);
                        command_send <= '1;
                        state <= TR_RECV_DATA;
                    end
                    TR_RECV_DATA: begin : TrRecvData
                        incoming[index] <= response_data;
                        if (index + 1 == NSAVEDATA) begin
                            state <= TR_STOP;
                        end else state <= TR_ASK_FOR_DATA;
                        index <= index + 1;
                    end
                    TR_WRITE_CYCLE: begin : TrWriteCycle
                        if (response_nack) state <= TR_FAULT;
                        // If we've sent a whole page (16 bytes), we need to send the next address
                        // manually. If this is the last byte, we should stop sending.
                        else if (4'(index) == '1 || index == NSAVEDATA - 1) begin
                            // Note, STOP doesn't currently check for NACKs... could be good to
                            // figure out what to do in that case, but I don't think there's much
                            // of a good way to respond except for faulting (which isn't public).
                            state <= TR_STOP;
                        end
                        command <= i2c::CMD_WRITE;
                        command_data <= save_data[int'(index)*8+:8];
                        command_send <= '1;
                        index <= index + 1;
                    end
                    TR_STOP: begin
                        command <= i2c::CMD_STOP;
                        command_send <= '1;
                        state <= TR_IDLE;
                        loading <= '0;
                        // Some saves require multiple transactions.
                        if (index == NSAVEDATA) saving <= '0;
                    end
                    TR_FAULT: begin
                        saving <= '0;
                        loading <= '0;
                        state <= TR_IDLE;  // Try to recover.
                        command <= i2c::CMD_STOP;
                        command_send <= '1;
                    end
                    default: ;
                endcase
        end
    end

`ifndef SYNTHESIS
    bit monitor_fault_expected = '0;
    int fault_count = '0;
    transaction_t prev_state = TR_IDLE;
    always_ff @(posedge clk) begin
        prev_state <= state;
        if (state == TR_FAULT && prev_state != TR_FAULT) begin
            fault_count++;
            if (!monitor_fault_expected)
                $error("save_load entered fault state (prev_state=%s)", prev_state.name());
        end

    end
`endif

endmodule
