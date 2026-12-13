`default_nettype none
package i2c;
    typedef enum logic [2:0] {
        /// Do nothing.
        CMD_IDLE,
        /// Generate a start condition.
        CMD_START,
        /// Generate a stop condition.
        CMD_STOP,
        /// Perform a byte transfer of `command_data`, then check for an ACK, storing whether one
        /// was received in `response_nack`.
        CMD_WRITE,
        /// Read a byte transfer into `response_data`, then send an ACK unless command_nack was set.
        CMD_READ
    } command_t;
endpackage

/// I2C controller.
///
/// Wait for `ready` to be high before invoking a command.
module i2c_controller #(
    /// Times `clk` has to cycle per SCL clock cycle.
    /// Rounded up to the next power of 2, must be 4 or larger.
    parameter CLK_DIV = clock::I2C_CLK_DIV
) (
    /// I2C controller clock.
    input logic clk,
    /// Async reset. While this is high, i2c controller is reset.
    input logic reset,

    // -- I2C bus --

    /// Data line.
    inout  wire sda,
    /// Clock line.
    output wire scl,

    // -- Controller command and control --

    /// This is set high when the controller is ready for a new command. Also, forced low whenever
    /// `command_send` is set high.
    output logic ready,
    /// What the I2C controller should do next, write `command_send = 1` to commit.
    input i2c::command_t command,
    /// If command is CMD_WRITE, this is the data to write.
    input logic [7:0] command_data,
    /// If command is CMD_READ, this is whether to NACK after reading is finished.
    input logic command_nack,
    /// When pulled high at the beginning of a clock cycle and ready for a new command, the next
    /// command is started.
    input logic command_send,

    // Target responses.
    output logic [7:0] response_data,
    output logic response_nack
);
    typedef enum logic [2:0] {
        IDLE,
        STARTING,
        STOPPING,
        WRITING,
        RECV_ACK_NACK,
        READING,
        TXMT_ACK_NACK,
        DONE
    } state_t;

    // https://vlsifacts.com/how-to-design-a-clock-divider-in-verilog/
    localparam int NTIMER = $clog2(CLK_DIV);
    logic [NTIMER - 1 : 0] timer = 0;

    state_t state = IDLE;
    logic [2:0] current_bit;
    logic [7:0] byte_buf;
    logic will_nack_after_read;
    assign ready = state == IDLE && !command_send;

    logic sda_ctrl = 1'b1;
    logic last_sda;
    logic sda_filtered;
    // Keeps the clock from falling so we don't tick while stopped.
    logic bus_stopped = '1;
    // Note, since these wires have pull up resistors, we just disable the tristate buffer when we
    // want them to be high.
    assign sda = sda_ctrl ? 1'bz : 1'b0;
    assign scl = (timer[NTIMER-1] | bus_stopped) ? 1'bz : 1'b0;

    // This triggers for one timer tick in the middle of SCL being low.
    // Used to write to SDA.
    logic scl_low_tick;
    // Same as above, but it triggers in the middle of SCL being high.
    // Used to create start/stop conditions or read from SDA.
    logic scl_high_tick;

    // e.g. if SCL is low when timer=0b0XXX, this will be 0b0100 (halfway through the low period).
    assign scl_low_tick  = timer == 'b1 << (NTIMER - 2);
    // Same thing as above but we set the high bit, so it's halfway through the high period.
    assign scl_high_tick = timer == (('b1 << (NTIMER - 1)) | 'b1 << (NTIMER - 2));

    always_ff @(posedge clk) begin
        // Don't run the timer while we're waiting for a command.
        // Note: holding timer at 0 pulls down the clock, so commands like STOP which need to leave
        // the bus high when finished must use the `bus_stopped` override.
        if (state == IDLE) timer <= '0;
        else timer <= timer + 1'b1;
        // Synchronizer
        last_sda <= sda;
        sda_filtered <= last_sda;
    end

    always_ff @(posedge clk, posedge reset) begin
        if (reset) begin : rst_handler  // Reset handler.
            state <= IDLE;
            current_bit <= '0;
            sda_ctrl <= '1;
            response_data <= '0;
            response_nack <= '0;
            bus_stopped <= '1;
        end else if (state == IDLE && command_send) begin : cmd_handler  // Command handler.
            response_data <= '0;
            response_nack <= '0;
            case (command)
                i2c::CMD_IDLE: state <= IDLE;
                i2c::CMD_START: state <= STARTING;
                i2c::CMD_STOP: state <= STOPPING;
                i2c::CMD_WRITE: begin : cmd_write
                    state <= WRITING;
                    byte_buf <= command_data;
                    current_bit <= '0;
                end
                i2c::CMD_READ: begin : cmd_read
                    state <= READING;
                    sda_ctrl <= '1;
                    current_bit <= '0;
                    will_nack_after_read <= command_nack;
                end
                default: state <= IDLE;
            endcase
        end else
            case (state)  // Normal state machine operation.
                IDLE: ;
                STARTING: begin : start_tick
                    // Generate start condition: bring sda high->low when scl is high.
                    if (scl_low_tick) sda_ctrl <= '1;
                    if (scl_high_tick) begin
                        state <= DONE;
                        sda_ctrl <= '0;
                        bus_stopped <= '0;
                    end
                end
                STOPPING: begin : stop_tick
                    // Generate stop condition: bring sda low->high when scl is high.
                    if (scl_low_tick) sda_ctrl <= '0;
                    if (scl_high_tick & sda_ctrl == '0) begin
                        state <= DONE;
                        sda_ctrl <= '1;
                        bus_stopped <= '1;
                    end
                end
                WRITING: begin : write_tick
                    if (scl_low_tick) begin
                        // Just feed it bits until we finish the byte we need to write.
                        // MSB (bit 7) is sent first.
                        byte_buf <= byte_buf << 1;
                        sda_ctrl <= byte_buf[7];
                    end
                    // Recv Ack/Nack must be entered after this high tick or it'll sample SDA one
                    // cycle too early.
                    if (scl_high_tick) begin
                        // Did we send the last bit yet?
                        if (current_bit == 3'd7) state <= RECV_ACK_NACK;
                        else current_bit <= current_bit + 1;
                    end
                end
                RECV_ACK_NACK: begin : recv_ack_tick
                    // Release sda, then check what the target thinks.
                    if (scl_low_tick) sda_ctrl <= '1;
                    if (scl_high_tick) begin
                        response_nack <= sda_filtered;
                        state <= DONE;
                    end
                end
                READING: begin : read_tick
                    if (scl_high_tick) begin
                        byte_buf <= {byte_buf[6:0], sda_filtered};
                        // Did we read the last bit yet?
                        if (current_bit == 3'd7) begin
                            state <= TXMT_ACK_NACK;
                        end else current_bit <= current_bit + 1;
                    end
                end
                TXMT_ACK_NACK: begin : txmt_ack_tick
                    if (scl_low_tick) sda_ctrl <= will_nack_after_read;
                    if (scl_high_tick) begin
                        state <= DONE;
                        response_data <= byte_buf;
                    end
                end
                // Wait for the current clock cycle to finish before going back to idle.
                DONE: if (timer == '0) state <= IDLE;
                default: begin
`ifndef SYNTHESIS
                    $error("Entered unreachable state");
`endif
                    state <= IDLE;
                end
            endcase
    end
endmodule
