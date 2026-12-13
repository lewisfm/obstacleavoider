// Implements an EEPROM chip.

`timescale 1ns / 1ps

`include "savedata/i2c_target_model.svh"

module eeprom_model #(
    parameter savedata::savedata_t SAVE_DATA = savedata::TEST_DATA
) (
    output logic sda_in,
    input  logic sda_low,
    input  logic scl_low
);
    localparam int NSAVEDATA = $bits(SAVE_DATA) / 8;
    localparam MEM_BYTES = 256;
    localparam PAGE_SIZE = 16;

    typedef logic [0:NSAVEDATA-1][7:0] savedata_bytes_t;
    typedef logic [0:MEM_BYTES-1][7:0] mem_bytes_t;
    typedef logic [7:0] cursor_t;

    tri1 sda, scl;

    // Assignments from controller.
    assign sda = sda_low ? '0 : 'z;
    assign scl = scl_low ? '0 : 'z;
    assign sda_in = sda;

    i2c_target_model #(
        .ADDR(7'b1010_000)
    ) target (
        .sda(sda),
        .scl(scl)
    );

    savedata_bytes_t initial_data = savedata_bytes_t'(SAVE_DATA);
    mem_bytes_t data = '1;
    cursor_t cursor = '0;
    logic did_write = '0;
    bit busy = 0;

    savedata::savedata_t saved_data;
    assign saved_data = savedata::savedata_t'(data[0:NSAVEDATA-1]);

    task automatic handle_read_start();
        forever begin
            @(posedge target.active);
            if (target.controller_reading) begin
                for (int i = 0; i < MEM_BYTES; i++) begin
                    int addr = (int'(cursor) + i) % MEM_BYTES;
                    target.tx_queue.push_back(data[addr]);
                end
            end
        end
    endtask

    task automatic handle_read_done();
        int consumed;
        forever begin
            @(negedge target.active);
            consumed = MEM_BYTES - target.tx_queue.size();
            cursor = unsigned'(8'((int'(cursor) + consumed) % MEM_BYTES));
            target.tx_queue = {};
        end
    endtask

    task automatic handle_write();
        int page_base, page_offset;
        logic [7:0] page[PAGE_SIZE];
        forever begin
            // Clock until we start getting data
            while (target.received.size() == 0) @(posedge scl);

            // Get our cursor, figure out what page we're using and where in that page.
            cursor = target.received.pop_front();
            page_base = int'(cursor) / PAGE_SIZE * PAGE_SIZE;
            page_offset = int'(cursor) % PAGE_SIZE;
            did_write = '0;

            // Fill out contents of page in case the entire thing isn't written.
            for (int i = 0; i < PAGE_SIZE; i++) page[i] = data[page_base+i];

            // Read bytes from the controller, if any.
            busy = 1;
            forever begin
                // Clock until we start getting data, or the transaction ends.
                while (target.received.size() == 0 && target.active) begin
                    @(posedge scl or negedge target.active);
                end
                if (!target.active) begin
                    break;
                end

                page[page_offset] = target.received.pop_front();
                page_offset = (page_offset + 1) % PAGE_SIZE;
                did_write = '1;
            end

            cursor = cursor_t'(page_base + page_offset);

            if (did_write) begin
                target.nack_control = '1;
                #5_000_000;  // 5ms page write time, per the EEPROM's data sheet
                // Copy all bytes from the page back into data.
                for (int i = 0; i < PAGE_SIZE; i++) begin
                    data[page_base+i] = page[i];
                end
                target.nack_control = '0;
            end
            busy = 0;
        end
    endtask

    initial begin
        for (int i = 0; i < $size(initial_data); i++) begin
            data[i] = initial_data[i];
        end

        fork
            handle_read_start();
            handle_read_done();
            handle_write();
        join
    end

endmodule
