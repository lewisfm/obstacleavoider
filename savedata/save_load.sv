// I2C EEPROM save/load system. This is how you get the save data!
// Make a save_load and wait for `busy` to be 0.
// Then the save data from the last run is available from `loaded_data`.
// To save new data, set `save_data` to the new data and set `save` to 1.

`default_nettype none
package savedata;
    // Short character, 0 is space and 1 to 26 is A-Z.
    typedef logic [4:0] char5_t;

    typedef struct packed {
        // Name of the player, as an exactly 6-character-long string.
        // Player name is 0:4 instead of 4:0 so that element 0 is stored first in EEPROM.
        char5_t [0:5] player_name;
        // The time, in seconds, of the player's run.
        logic [9:0]   score_time;
    } score_t;

    // All save data for the save. This is a multiple of 8 to make it easy to use with EEPROM.
    typedef struct packed {
        // 5 most recent scores, or high scores if we get it working.
        score_t [0:4] scores;
    } savedata_t;
endpackage

module save_load (
    input logic clk,
    input logic reset,

    // I2C bus.
    inout  wire  sda,
    output logic scl,

    // Module control.
    input savedata::savedata_t save_data,
    output savedata::savedata_t loaded_data,
    output logic busy,
    input logic save
);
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

    localparam SAVEDATA_INDEX_BITS = $clog2($bits(savedata::savedata_t) / 8);
    localparam logic [SAVEDATA_INDEX_BITS-1:0] NSAVEDATA = $bits(savedata::savedata_t) / 8;
    logic [SAVEDATA_INDEX_BITS-1:0] index = '0;
    // Each time this wraps around we need to start a new write cycle.
    logic [3:0] write_cycle_counter = '0;

    logic [7:0] incoming[NSAVEDATA];
    assign loaded_data = savedata::savedata_t'(incoming);

    i2c_controller i2cc (
        .clk          (clk),
        .reset        (reset),
        .sda          (sda),
        .scl          (scl),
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
            write_cycle_counter <= '0;
            state <= TR_IDLE;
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
                        if (have_addressed) state <= TR_ASK_FOR_DATA;
                        else state <= TR_SEND_ADDR;
                    end
                    // We've told the EEPROM we're talking to it. Is it there? If so, let's tell it
                    // where we want to access.
                    TR_SEND_ADDR: begin : TrSendAddr
                        if (response_nack) state <= TR_FAULT;
                        else begin
                            command <= i2c::CMD_WRITE;
                            // Word address we want to access. We put all data at the start.
                            command_data <= 8'h00;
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
                        if (write_cycle_counter == '1);  //TODO
                    end
                    TR_STOP: begin
                        command <= i2c::CMD_STOP;
                        command_send <= '1;
                        state <= TR_IDLE;
                        loading <= '0;
                        saving <= '0;
                    end
                    TR_FAULT: ;
                    default:  ;
                endcase
        end
    end

`ifndef SYNTHESIS
    transaction_t prev_state = TR_IDLE;
    always_ff @(posedge clk) begin
        prev_state <= state;
        if (state == TR_FAULT && prev_state != TR_FAULT)
            $error("save_load entered fault state (prev_state=%s)", prev_state.name());
    end
`endif

endmodule
