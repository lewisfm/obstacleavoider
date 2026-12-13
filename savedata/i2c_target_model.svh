// This is a header so that APIO doesn't try to synthesize it. It's also not a testbench because
// there's no DUT.

// Module which mocks an I2C target.
// It responds to address `ADDR`, and automatically saves things the controller writes to it for
// testing purposes (you can the read bytes with "model.received.pop_front()"). Similarly, bytes
// pushed to the `tx_queue` are sent when the controller reads.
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
    bit verbose = 0;


    bit t_partial_recv = 0;
    bit t_transmitting = 0;

    // Sample 8 bits from SDA.
    task automatic recv_byte(output logic [7:0] data);
        // MSB is transmitted first, so start there (7) and work down to LSB (0).
        for (int i = 7; i >= 0; i--) begin
            // The data is only supposed to be defined when SCL is high.
            @(posedge scl);
            data[i] = sda;
            // Before this point we're not sure if this is actually a new transaction, since the
            // controller might be setting up for a STOP. But once we've entirely received the first
            // bit and the clock has fallen again, it must really be a transaction.
            @(negedge scl);
            t_partial_recv = 1;
        end
        if (verbose) $info("ctl->tgt: %b", data);
    endtask

    // Pop from tx_queue and send it. Should be called with SCL low; leaves SCL low.
    task automatic txmt_byte();
        logic [7:0] data;
        t_transmitting = 1;
        if (tx_queue.size == 0) $error("Target read past the end of its TX queue!");
        data = tx_queue.pop_front();

        for (int i = 7; i >= 0; i--) begin
            sda_low = !data[i];
            @(negedge scl);
        end
        // Release SDA
        sda_low = '0;
        if (verbose) $info("tgt->ctl: %b", data);

        // Did controller nack us?
        @(posedge scl);
        nacked = sda;
        @(negedge scl);
        t_transmitting = 0;
    endtask

    // Bring SDA low for a cycle to show we're here (or don't, if nack=1).
    task automatic send_ack(input bit nack = 0);
        if (verbose) $info("Target is ACKing (NACK=%b)", nack);
        sda_low = !nack;
        @(negedge scl);
        // If we're stopped during send_ack, that's flaky because it only works if we're NACKing.
        // If we're stopped once we start getting data from recv_byte, that's just misplaced but
        // it's still not clear what the target should do.
        t_partial_recv = 0;
        sda_low = '0;
    endtask : send_ack

    // If SDA changes while the clock is high, that's a start or stop.
    always @(sda) begin
        if (scl) begin
            // These are blocking because the transaction logic uses them immediately after the
            // stop/start event to decide what to do, so the values ned to be ready then.
            started = !sda;
            if (verbose) $info("Bus Event: %s", started ? "Start" : "Stop");
            if (started) starts += 1;
            else stops += 1;
        end
    end

    task automatic transact();
        logic [7:0] data;
        if (verbose) $info("Begin transaction");
        nacked = 0;
        active = 0;

        recv_byte(data);
        active = (data[7:1] == ADDR && !nack_control);
        if (verbose) $info("Got control byte: %b (ACKing = %b)", data, active);
        controller_reading = data[0];
        send_ack(.nack(!active));
        // Ignore everything until the next STOP or repeated START.
        if (!active) wait (0);

        if (controller_reading) begin
            if (verbose) $info("Target is talking now (%0d bytes in queue).", tx_queue.size());
            while (started && !nacked) begin
                txmt_byte();
            end
        end else begin
            if (verbose) $info("Controller is talking now.");
            while (started) begin
                recv_byte(data);
                received.push_back(data);
                send_ack(.nack(nack_write));
            end
        end
        if (verbose) $info("Complete transaction");
        wait (0);
    endtask

    initial begin
        forever begin
            // If we're stopped, wait to start again before transacting.
            wait (started);
            fork
                transact();
                // Check for stop or repeated start (SDA changes while SCL high)
                do @(sda); while (!scl);
            join_any
            disable fork;

            assert (!t_partial_recv)
            else
                $error(
                    "Target didn't finish reading before the controller sent a %s",
                    started ? "repeated START" : "STOP"
                );
            // If the controller stops us while we're talking, that's flaky because it only works
            // if we happen to not be holding the data line low during the STOP.
            assert (!t_transmitting)
            else
                $error(
                    "Controller sent a %s while the target owned the data line",
                    started ? "repeated START" : "STOP"
                );

            active = 0;
            sda_low = 0;
            t_transmitting = 0;
            t_partial_recv = 0;
        end
    end
endmodule
