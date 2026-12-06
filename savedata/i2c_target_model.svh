module i2c_target_model #(
    // Address the target should respond to. Technically the EEPROM has multiple of these, but this
    // should be good enough for testing.
    parameter logic [6:0] ADDR
) (
    inout wire sda,
    input wire scl
);
    logic sda_low = '0;
    assign sda = sda_low ? '0 : 'z;

    // Queue of the most recently received data.
    logic [7:0] received[$];
    // Data that will be sent when the controller reads.
    logic [7:0] tx_queue[$];

    // If true, always nacks the control byte, even if it's the right address.
    bit nack_control = 0;
    // If true, NACK the controller's writes.
    bit nack_write = 0;

    // Target state.

    // True when the controller has started a transaction and not stopped it.
    bit started = 0;
    // True when started and the controller has written our address.
    bit active = 0;
    // True when the controller NACKed, reset to 0 on each new transaction.
    bit nacked = 0;
    // True when the read-not-write bit was set in the control byte.
    bit controller_reading = 0;
    // Number of starts and stops seen by the target.
    int starts = 0, stops = 0;

    // Sample 8 bits from SDA.
    task automatic recv_byte(output logic [7:0] data);
        // MSB is transmitted first, so start there (7) and work down to LSB (0).
        for (int i = 7; i >= 0; i--) begin
            // The data is only supposed to be defined when SCL is high.
            @(posedge scl);
            data[i] = sda;
        end
        $info("ctl->ctl: %b", data);
    endtask

    // Pop from tx_queue and send it. Should be called with SCL low; leaves SCL low.
    task automatic txmt_byte();
        logic [7:0] data = tx_queue.pop_front();

        $info("tgt->ctl: %b", data);
        for (int i = 7; i >= 0; i--) begin
            sda_low = !data[i];
            @(negedge scl);
        end
        // Release SDA
        sda_low = '0;

        // Did controller nack us?
        @(posedge scl);
        nacked = sda;
        @(negedge scl);
    endtask

    // Bring SDA low for a cycle to show we're here (or don't, if nack=1).
    task automatic send_ack(input bit nack = 0);
        $info("Target is ACKing (NACK=%b)", nack);
        @(negedge scl);
        sda_low = !nack;
        @(negedge scl);
        sda_low = '0;
    endtask : send_ack

    // If SDA changes while the clock is high, that's a start or stop.
    always @(sda) begin
        if (scl) begin
            started <= !sda;
            $info("Bus Event: %s", sda ? "Stop" : "Start");
            if (sda) stops <= stops + 1;
            else starts <= starts + 1;
        end
    end

    task automatic transact();
        logic [7:0] data;
        nacked = 0;

        recv_byte(data);
        active = (data[7:1] == ADDR && !nack_control);
        $info("Got control byte: %b (ACKing = %b)", data, active);
        controller_reading = data[0];
        send_ack(.nack(!active));
        if (!active) return;

        if (controller_reading) begin
            $info("Target is talking now (%0d bytes in queue).", tx_queue.size());
            while (started && !nacked) begin
                txmt_byte();
            end
        end else begin
            $info("Controller is talking now.");
            while (started) begin
                recv_byte(data);
                received.push_back(data);
                send_ack(.nack(nack_write));
            end
        end
    endtask

    initial begin
        // FIXME: if the controller sends a stop during the recv_byte this will break.
        forever begin
            @(posedge started);
            while (started) begin
                $info("Begin transaction");
                transact();
                // Wait for the next start or stop (sda changes while scl high).
                do @(sda); while (!scl);
            end
        end
    end
endmodule
