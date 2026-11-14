
typedef enum logic [2:0] {
    I2C_IDLE,
    I2C_START,
    I2C_STOP,
    I2C_WRITE,
    I2C_READ
} i2c_command_t;

/// I2C controller
module i2c_controller #(
    /// Times `clk` has to toggle per SCL clock cycle.
    parameter CLK_DIV = 100
) (
    /// I2C controller clock.
    input logic clk,
    /// Async reset. While this is high, i2c controller is reset.
    input logic reset,

    // -- I2C bus --

    /// Data line.
    inout wire sda,
    /// Clock line.
    output wire scl,

    // -- Controller command and control --

    /// Ready for a new command.
    output logic ready,
    input i2c_command_t command,
    input logic [7:0] command_arg,
    input logic command_nack,
    input logic command_send,

    // Target responses.

    output logic response_ready,
    output logic [7:0] response_data,
    output logic response_nack
);
    typedef enum logic [2:0] {
        IDLE,
        STARTING,
        STOPPING,
        WRITING
    } state_t;

    // https://vlsifacts.com/how-to-design-a-clock-divider-in-verilog/
    localparam int NTIMER = $clog2(CLK_DIV);
    logic [NTIMER - 1 : 0] timer = 0;
    always_ff @(posedge clk) begin
        timer <= timer + 'b1;
    end

    state_t state = IDLE;
    logic [2:0] current_bit;
    logic [7:0] byte_to_write;
    logic nack_expected;
    assign ready = state == I2C_IDLE;

    logic sda_ctrl = 0;
    // Note, since these wires have pull up resistors, we just disable the tristate buffer when we
    // want them to be high.
    assign sda = sda_ctrl ? 1'bz : 1'b0;
    assign scl = timer[NTIMER - 1] ? 1'bz : 1'b0;

    // This triggers for one timer tick in the middle of SCL being low.
    // Used to access SDA.
    logic scl_low_tick;
    // Same as above, but it triggers in the middle of SCL being high.
    // Used to create start/stop conditions.
    logic scl_high_tick;

    // e.g. if SCL is low when timer=0b0XXX, this will be 0b0100 (halfway through the low period).
    assign scl_low_tick = timer == 'b1 << (NTIMER - 2);
    // Same thing as above but we set the high bit, so it's halfway through the high period.
    assign scl_high_tick = timer == (('b1 << (NTIMER - 1)) | 'b1 << (NTIMER - 2));

    always_ff @(posedge clk, posedge reset) begin
        if (reset) begin: rst_handler // Reset handler.
            state <= IDLE;
            current_bit <= '0;
            sda_ctrl <= '0;
            response_ready <= '0;
            response_data <= '0;
            response_nack <= '0;
        end else if (command_send & ready) begin: cmd_handler // Command handler.
            case (command)
                I2C_START: state <= STARTING;
                I2C_STOP: state <= STOPPING;
                I2C_IDLE: state <= IDLE;
                I2C_WRITE: $error("i2c: write unimplemented");
                I2C_READ: $error("i2c: read unimplemented");
                default: state <= IDLE;
            endcase
        end else case (state) // Normal state machine operation.
            IDLE: ;
            STARTING:
                // Generate start condition: bring sda high->low when scl is high.
                if (scl_high_tick) begin: start_tick
                    state <= IDLE;
                    sda_ctrl <= 1'b0;
                end
            STOPPING:
                // Generate stop condition: bring sda low->high when scl is high.
                if (scl_high_tick) begin: stop_tick
                    state <= IDLE;
                    sda_ctrl <= 1'b1;
                end
            WRITING:
                if (scl_low_tick) begin: write_tick
                    if (current_bit == 3'd7) state <= IDLE;
                    else begin

                    end
                end
            default:
                $fatal(1, "Unreachable");
        endcase
    end
endmodule
