`timescale 1ns/1ps

module apb_master_wait_test (
    input  logic pclk,
    input  logic start,
    output logic done = 1'b0
);
    localparam logic [31:0] READ_ADDR = 32'h7000_0004;
    localparam logic [31:0] WRITE_ADDR = 32'h7000_0008;
    localparam logic [31:0] READ_DATA = 32'h89AB_CDEF;
    localparam logic [31:0] WRITE_DATA = 32'h7654_3210;

    logic presetn = 1'b0;
    logic req_valid = 1'b0, req_ready, req_write = 1'b0;
    logic [31:0] req_addr = '0, req_wdata = '0;
    logic rsp_valid, rsp_error;
    logic [31:0] rsp_rdata;
    logic [31:0] paddr, pwdata, prdata = '0;
    logic psel, penable, pwrite, pready = 1'b0, pslverr = 1'b0;

    apb_master dut (
        .pclk, .presetn,
        .req_valid, .req_ready, .req_write, .req_addr, .req_wdata,
        .rsp_valid, .rsp_rdata, .rsp_error,
        .paddr, .pwdata, .psel, .penable, .pwrite, .prdata, .pready, .pslverr
    );

    task automatic begin_transfer(input bit write_op, input logic [31:0] address,
                                  input logic [31:0] data);
        @(negedge pclk);
        if (req_ready !== 1'b1 || rsp_valid !== 1'b0)
            $fatal(1, "Master not idle before wait-state test");
        req_valid = 1'b1;
        req_write = write_op;
        req_addr = address;
        req_wdata = data;

        @(negedge pclk);
        if ({psel, penable, pready} !== 3'b100 ||
            paddr !== address || pwrite !== write_op || pwdata !== data)
            $fatal(1, "Incorrect SETUP before wait-state test");
        req_valid = 1'b0;
        req_write = !write_op;
        req_addr = ~address;
        req_wdata = ~data;
    endtask

    task automatic hold_access(input int wait_cycles, input bit write_op,
                               input logic [31:0] address, input logic [31:0] data);
        // The first sample is at the start of ACCESS. Each further sample
        // follows a rising edge with PREADY held low.
        for (int elapsed = 0; elapsed <= wait_cycles; elapsed++) begin
            @(negedge pclk);
            if ({psel, penable, pready, req_ready, rsp_valid} !== 5'b11000 ||
                paddr !== address || pwrite !== write_op || pwdata !== data)
                $fatal(1, "Master changed the bus or completed while PREADY=0");
        end
    endtask

    task automatic complete_transfer(input logic [31:0] data, input bit error);
        prdata = data;
        pslverr = error;
        pready = 1'b1;
        @(negedge pclk);
        if ({psel, penable, req_ready, rsp_valid, rsp_error} !== {4'b0011, error} ||
            rsp_rdata !== data)
            $fatal(1, "Incorrect response when PREADY rises");
        pready = 1'b0;
        pslverr = 1'b0;
        prdata = '0;
        @(negedge pclk);
        if (rsp_valid !== 1'b0 || req_ready !== 1'b1)
            $fatal(1, "Master response must be a one-cycle pulse");
    endtask

    initial begin
        wait (start === 1'b1);
        @(negedge pclk);
        presetn = 1'b1;
        $display("--- Isolated APB master with a controlled responder ---");

        begin_transfer(0, READ_ADDR, '0);
        hold_access(3, 0, READ_ADDR, '0);
        complete_transfer(READ_DATA, 0);
        $display("[%0t ns] PASS WAIT READ: 3 cycles, data=0x%08h", $time, READ_DATA);

        begin_transfer(1, WRITE_ADDR, WRITE_DATA);
        hold_access(2, 1, WRITE_ADDR, WRITE_DATA);
        complete_transfer('0, 1);
        $display("[%0t ns] PASS WAIT WRITE: 2 cycles, PSLVERR=1", $time);

        begin_transfer(1, WRITE_ADDR, WRITE_DATA);
        hold_access(1, 1, WRITE_ADDR, WRITE_DATA);
        presetn = 1'b0;
        @(negedge pclk);
        if ({psel, penable, req_ready, rsp_valid, rsp_error} !== 5'b00000 ||
            paddr !== '0 || pwdata !== '0 || rsp_rdata !== '0)
            $fatal(1, "Reset failed to cancel a waiting transfer");
        presetn = 1'b1;
        @(negedge pclk);
        if (req_ready !== 1'b1 || rsp_valid !== 1'b0)
            $fatal(1, "Master did not recover from reset during ACCESS");
        $display("[%0t ns] PASS WAIT RESET: abort without a response", $time);

        done = 1'b1;
    end
endmodule
